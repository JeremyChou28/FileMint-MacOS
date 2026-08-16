import AppKit
import FinderSync
import OSLog
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    private struct CustomTemplateRequest {
        let template: FileMintTemplate
        let baseName: String
    }

    @Published var templates: [FileMintTemplate] {
        didSet { scheduleTemplateSave() }
    }

    @Published var settings: FileMintSettings {
        didSet { scheduleSettingsSave() }
    }

    @Published var selectedTemplateID: UUID?
    @Published var selectedSection: SidebarSection = .templates
    @Published var presentedError: PresentableError?
    @Published var statusMessage = "Ready"
    @Published var lastCreatedFileURL: URL?
    @Published private(set) var isFinderExtensionEnabled = FIFinderSyncController.isExtensionEnabled

    var onSettingsRequested: (() -> Void)?
    var onFinderRequestFinished: (() -> Void)?

    private let logger = Logger(
        subsystem: "com.jianpingzhou.FileMint",
        category: "Application"
    )

    private var templateSaveTask: Task<Void, Never>?
    private var settingsSaveTask: Task<Void, Never>?
    private var isLoading = true
    private var didOfferBroadAccessSetup = false
    private var hasHandledExternalURL = false
    private var isHandlingFinderRequest = false

    init() {
        templates = FileMintDataStore.loadTemplates()
        settings = FileMintDataStore.loadSettings()
        selectedTemplateID = templates.finderVisibleTemplates.first?.id ?? templates.first?.id
        isLoading = false
        FileMintDataStore.broadcastConfiguration(templates: templates, settings: settings)
    }

    deinit {
        templateSaveTask?.cancel()
        settingsSaveTask?.cancel()
    }

    func refreshExtensionStatus() {
        isFinderExtensionEnabled = FIFinderSyncController.isExtensionEnabled
    }

    func openExtensionSettings() {
        FIFinderSyncController.showExtensionManagementInterface()
        refreshExtensionStatus()
    }

    func handle(url: URL) {
        guard url.scheme == "filemint" else {
            return
        }

        hasHandledExternalURL = true
        logger.info("Received FileMint URL with action \(url.host ?? "unknown", privacy: .public)")

        switch url.host {
        case "create":
            beginFinderRequest()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                self.handleCreateURL(url)
            }
        case "custom":
            beginFinderRequest()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                self.handleCustomCreateURL(url)
            }
        case "terminal":
            beginFinderRequest()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                self.handleTerminalURL(url)
            }
        default:
            selectedSection = .folders
            onSettingsRequested?()
        }
    }

    func addTemplate() {
        let nextSortIndex = (templates.map(\.sortIndex).max() ?? 0) + 10
        let template = FileMintTemplate(
            title: "Custom File",
            fileExtension: "txt",
            payloadKind: .empty,
            symbolName: "doc.badge.plus",
            sortIndex: nextSortIndex
        )

        templates.append(template)
        selectedTemplateID = template.id
        selectedSection = .templates
        statusMessage = "Added custom template"
    }

    func duplicateTemplate(_ template: FileMintTemplate) {
        var copy = template
        copy.id = UUID()
        copy.title = "\(template.title) Copy"
        copy.isBuiltIn = false
        copy.sortIndex = (templates.map(\.sortIndex).max() ?? 0) + 10
        templates.append(copy)
        selectedTemplateID = copy.id
        selectedSection = .templates
        statusMessage = "Duplicated template"
    }

    func deleteSelectedTemplate() {
        guard let selectedTemplateID,
              let index = templates.firstIndex(where: { $0.id == selectedTemplateID }),
              !templates[index].isBuiltIn
        else {
            return
        }

        templates.remove(at: index)
        self.selectedTemplateID = templates.finderVisibleTemplates.first?.id ?? templates.first?.id
        statusMessage = "Deleted template"
    }

    func resetTemplates() {
        templates = FileMintDefaultTemplates.all
        selectedTemplateID = templates.finderVisibleTemplates.first?.id ?? templates.first?.id
        statusMessage = "Restored default templates"
    }

    func chooseFoldersForAccess() {
        let panel = NSOpenPanel()
        panel.title = "Add FileMint Folders"
        panel.message = "Choose folders where FileMint can create files."
        panel.prompt = "Add"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK else {
            return
        }

        addFolderAccess(for: panel.urls)
    }

    func chooseBroadFolderAccess() {
        requestBroadFolderAccess(preferredURL: FileManager.default.homeDirectoryForCurrentUser)
    }

    func offerBroadAccessSetupIfNeeded() {
        guard !didOfferBroadAccessSetup else {
            return
        }

        didOfferBroadAccessSetup = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard !self.hasHandledExternalURL else {
                return
            }

            let homeURL = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL
            guard !self.hasFolderAccess(homeURL) else {
                return
            }

            let alert = NSAlert()
            alert.messageText = "Set Up FileMint Everywhere"
            alert.informativeText = "Grant access to your Home folder so FileMint can create files from Finder in Desktop, Documents, Downloads, and other folders under your account."
            alert.addButton(withTitle: "Grant Home Folder")
            alert.addButton(withTitle: "Later")
            alert.alertStyle = .informational

            guard alert.runModal() == .alertFirstButtonReturn else {
                return
            }

            self.requestBroadFolderAccess(preferredURL: homeURL)
        }
    }

    @discardableResult
    private func requestBroadFolderAccess(preferredURL: URL) -> Bool {
        let panel = NSOpenPanel()
        panel.title = "Grant FileMint Access"
        panel.message = "Select your Home folder, a drive, or another parent folder where FileMint should be able to create files."
        panel.prompt = "Grant Access"
        panel.directoryURL = preferredURL
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK else {
            return false
        }

        addFolderAccess(for: panel.urls)
        return true
    }

    func removeFolderPath(_ path: String) {
        settings.monitoredFolderPaths.removeAll { $0 == path }
        settings.folderAccessGrants.removeAll { $0.path == path }
        if settings.monitoredFolderPaths.isEmpty {
            settings.monitoredFolderPaths = FileMintSettings.default.monitoredFolderPaths
        }
        statusMessage = "Removed folder access"
    }

    func createTestFile(in folderURL: URL, template: FileMintTemplate) {
        let stopAccess = SecurityScopedFolderAccess.scopedAccess(for: folderURL, settings: settings)
        defer { stopAccess?() }

        do {
            let created = try FileCreator().createFile(
                from: template,
                in: folderURL,
                baseName: settings.defaultBaseName,
                conflictResolution: settings.conflictResolution
            )
            lastCreatedFileURL = created.url
            statusMessage = "Created \(created.url.lastPathComponent)"
            revealOrOpen(url: created.url)
        } catch {
            present(error)
        }
    }

    func revealOrOpen(url: URL) {
        if settings.openAfterCreate {
            NSWorkspace.shared.open(url)
        } else if settings.revealAfterCreate {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }

    func present(_ error: Error) {
        if isHandlingFinderRequest {
            let alert = NSAlert()
            alert.messageText = "FileMint"
            alert.informativeText = error.localizedDescription
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        } else {
            presentedError = PresentableError(message: error.localizedDescription)
        }
    }

    func addFolderAccess(for urls: [URL]) {
        var updatedSettings = settings
        var addedCount = 0

        for url in urls {
            do {
                let grant = try SecurityScopedFolderAccess.makeReadWriteGrant(for: url)
                if !updatedSettings.monitoredFolderPaths.contains(grant.path) {
                    updatedSettings.monitoredFolderPaths.append(grant.path)
                    addedCount += 1
                }
                updatedSettings.folderAccessGrants.removeAll { $0.path == grant.path }
                updatedSettings.folderAccessGrants.append(grant)
            } catch {
                present(error)
            }
        }

        settings = updatedSettings
        if addedCount > 0 {
            statusMessage = "Added \(addedCount) folder\(addedCount == 1 ? "" : "s")"
        }
    }

    private func handleCreateURL(_ url: URL) {
        defer { finishFinderRequest() }

        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let templateIDString = components.queryItemValue(named: "template"),
              let templateID = UUID(uuidString: templateIDString),
              let template = templates.first(where: { $0.id == templateID })
        else {
            present(FileMintAppError.invalidFinderRequest)
            return
        }

        guard let folderURL = destinationFolder(from: components) else {
            return
        }
        guard let baseName = promptForBaseName(template: template) else {
            return
        }

        createFromFinder(template: template, baseName: baseName, folderURL: folderURL)
    }

    private func handleCustomCreateURL(_ url: URL) {
        defer { finishFinderRequest() }

        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            present(FileMintAppError.invalidFinderRequest)
            return
        }

        guard let folderURL = destinationFolder(from: components) else {
            return
        }
        guard let request = promptForCustomTemplate() else {
            return
        }

        createFromFinder(template: request.template, baseName: request.baseName, folderURL: folderURL)
    }

    private func handleTerminalURL(_ url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            present(FileMintAppError.invalidFinderRequest)
            finishFinderRequest()
            return
        }

        guard let folderURL = terminalFolder(from: components) else {
            finishFinderRequest()
            return
        }

        openTerminalFromFinder(folderURL: folderURL)
    }

    private func createFromFinder(template: FileMintTemplate, baseName: String, folderURL: URL) {
        guard ensureFolderAccess(folderURL, purpose: .createFile) else {
            return
        }

        let stopAccess = SecurityScopedFolderAccess.scopedAccess(for: folderURL, settings: settings)
        defer { stopAccess?() }

        do {
            let created = try FileCreator().createFile(
                from: template,
                in: folderURL,
                baseName: baseName,
                conflictResolution: settings.conflictResolution
            )
            lastCreatedFileURL = created.url
            statusMessage = "Created \(created.url.lastPathComponent)"
            logger.info("Created \(created.url.path, privacy: .public)")
        } catch {
            logger.error("Could not create file in \(folderURL.path, privacy: .public): \(error.localizedDescription, privacy: .public)")
            present(error)
        }
    }

    private func openTerminalFromFinder(folderURL: URL) {
        guard ensureFolderAccess(folderURL, purpose: .openTerminal) else {
            finishFinderRequest()
            return
        }

        let stopAccess = SecurityScopedFolderAccess.scopedAccess(for: folderURL, settings: settings)

        guard let terminalURL = terminalApplicationURL() else {
            stopAccess?()
            present(FileMintAppError.terminalNotFound)
            finishFinderRequest()
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true

        NSWorkspace.shared.open(
            [folderURL],
            withApplicationAt: terminalURL,
            configuration: configuration
        ) { [weak self] _, error in
            Task { @MainActor in
                stopAccess?()
                if let error {
                    self?.logger.error("Could not open Terminal in \(folderURL.path, privacy: .public): \(error.localizedDescription, privacy: .public)")
                    self?.present(FileMintAppError.terminalOpenFailed(error.localizedDescription))
                }
                self?.finishFinderRequest()
            }
        }
    }

    private func destinationFolder(from components: URLComponents) -> URL? {
        if let folderPath = components.queryItemValue(named: "folder"),
           !folderPath.isEmpty {
            return URL(fileURLWithPath: folderPath, isDirectory: true).standardizedFileURL
        }

        let panel = NSOpenPanel()
        panel.title = "Choose Where to Create the File"
        panel.message = "Finder did not provide a target folder. Choose the folder where FileMint should create the file."
        panel.prompt = "Choose Folder"
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK,
              let selectedURL = panel.url
        else {
            return nil
        }

        addFolderAccess(for: [selectedURL])
        return selectedURL.standardizedFileURL
    }

    private func terminalFolder(from components: URLComponents) -> URL? {
        if let folderPath = components.queryItemValue(named: "folder"),
           !folderPath.isEmpty {
            return URL(fileURLWithPath: folderPath, isDirectory: true).standardizedFileURL
        }

        let panel = NSOpenPanel()
        panel.title = "Choose Terminal Folder"
        panel.message = "Finder did not provide a target folder. Choose the folder to open in Terminal."
        panel.prompt = "Open in Terminal"
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK,
              let selectedURL = panel.url
        else {
            return nil
        }

        addFolderAccess(for: [selectedURL])
        return selectedURL.standardizedFileURL
    }

    private func ensureFolderAccess(_ folderURL: URL, purpose: FolderAccessPurpose) -> Bool {
        if hasFolderAccess(folderURL) {
            return true
        }

        let alert = NSAlert()
        alert.messageText = "Grant Access to \(folderURL.displayNameForPrompt)"
        alert.informativeText = purpose.accessMessage(for: folderURL)
        alert.addButton(withTitle: "Grant Access")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .informational

        guard alert.runModal() == .alertFirstButtonReturn else {
            return false
        }

        let panel = NSOpenPanel()
        panel.title = "Grant FileMint Access"
        panel.message = purpose.panelMessage(for: folderURL)
        panel.prompt = "Grant Access"
        panel.directoryURL = folderURL.deletingLastPathComponent()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK,
              let grantedURL = panel.url
        else {
            return false
        }

        addFolderAccess(for: [grantedURL])

        if hasFolderAccess(folderURL) {
            return true
        }

        present(FileMintAppError.folderAccessNotGranted(folderURL.path))
        return false
    }

    private func terminalApplicationURL() -> URL? {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") {
            return url
        }

        let candidates = [
            "/System/Applications/Utilities/Terminal.app",
            "/Applications/Utilities/Terminal.app"
        ]

        return candidates
            .map { URL(fileURLWithPath: $0) }
            .first { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func hasFolderAccess(_ folderURL: URL) -> Bool {
        guard let stopAccess = SecurityScopedFolderAccess.scopedAccess(for: folderURL, settings: settings) else {
            return false
        }

        stopAccess()
        return true
    }

    private func promptForBaseName(template: FileMintTemplate) -> String? {
        guard let baseName = FileCreationPrompt.requestBaseName(
            title: template.title,
            fileExtension: template.fileExtension,
            initialName: settings.defaultBaseName
        ) else {
            return nil
        }

        return FilenamePolicy.safeBaseName(baseName)
    }

    private func promptForCustomTemplate() -> CustomTemplateRequest? {
        guard let input = FileCreationPrompt.requestCustomFile(initialName: settings.defaultBaseName) else {
            return nil
        }

        let fileExtension = FileExtensionValidator.normalized(input.fileExtension)
        guard FileExtensionValidator.isValid(fileExtension) else {
            present(FileMintAppError.invalidExtension)
            return nil
        }

        let payloadKind: FileMintPayloadKind
        switch fileExtension {
        case "docx":
            payloadKind = .wordDocument
        case "pptx":
            payloadKind = .powerpointPresentation
        case "xlsx":
            payloadKind = .excelWorkbook
        default:
            payloadKind = input.usesTextContent ? .text : .empty
        }

        let template = FileMintTemplate(
            title: "Custom \(fileExtension.uppercased())",
            fileExtension: fileExtension,
            payloadKind: payloadKind,
            textTemplate: "",
            symbolName: "doc.badge.plus"
        )

        return CustomTemplateRequest(
            template: template,
            baseName: FilenamePolicy.safeBaseName(input.baseName)
        )
    }

    private func beginFinderRequest() {
        isHandlingFinderRequest = true
    }

    private func finishFinderRequest() {
        isHandlingFinderRequest = false
        onFinderRequestFinished?()
    }

    private func scheduleTemplateSave() {
        guard !isLoading else { return }

        templateSaveTask?.cancel()
        let snapshot = templates
        templateSaveTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 250_000_000)
                try FileMintDataStore.saveTemplates(snapshot)
            } catch is CancellationError {
                return
            } catch {
                present(error)
            }
        }
    }

    private func scheduleSettingsSave() {
        guard !isLoading else { return }

        settingsSaveTask?.cancel()
        let snapshot = settings
        settingsSaveTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 250_000_000)
                try FileMintDataStore.saveSettings(snapshot)
            } catch is CancellationError {
                return
            } catch {
                present(error)
            }
        }
    }
}

private extension URLComponents {
    func queryItemValue(named name: String) -> String? {
        queryItems?.first { $0.name == name }?.value
    }
}

enum FileMintAppError: LocalizedError {
    case invalidFinderRequest
    case invalidExtension
    case folderAccessNotGranted(String)
    case terminalNotFound
    case terminalOpenFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidFinderRequest:
            return "FileMint could not understand the Finder request."
        case .invalidExtension:
            return "Enter a valid extension such as txt, md, py, docx, pptx, or xlsx."
        case .folderAccessNotGranted(let path):
            return "FileMint still does not have access to \(path). Select that folder, or one of its parent folders, when granting access."
        case .terminalNotFound:
            return "Terminal.app could not be found."
        case .terminalOpenFailed(let message):
            return "Terminal could not be opened: \(message)"
        }
    }
}

private enum FolderAccessPurpose {
    case createFile
    case openTerminal

    func accessMessage(for folderURL: URL) -> String {
        switch self {
        case .createFile:
            return "macOS requires permission before FileMint can create files here. Select this folder or a parent folder such as your Home folder to avoid being asked again for nearby locations."
        case .openTerminal:
            return "macOS requires permission before FileMint can pass this folder to Terminal. Select this folder or a parent folder such as your Home folder to avoid being asked again for nearby locations."
        }
    }

    func panelMessage(for folderURL: URL) -> String {
        switch self {
        case .createFile:
            return "Select \(folderURL.displayNameForPrompt), your Home folder, or another parent folder where FileMint should be able to create files."
        case .openTerminal:
            return "Select \(folderURL.displayNameForPrompt), your Home folder, or another parent folder where FileMint should be able to open Terminal."
        }
    }
}

private extension URL {
    var displayNameForPrompt: String {
        let name = lastPathComponent
        return name.isEmpty ? path : name
    }
}

struct PresentableError: Identifiable {
    let id = UUID()
    let message: String
}

enum SidebarSection: String, CaseIterable, Identifiable {
    case templates
    case folders
    case tryCreate

    var id: String { rawValue }

    var title: String {
        switch self {
        case .templates:
            return "Templates"
        case .folders:
            return "Finder Access"
        case .tryCreate:
            return "Try Create"
        }
    }

    var symbolName: String {
        switch self {
        case .templates:
            return "doc.on.doc"
        case .folders:
            return "folder.badge.gearshape"
        case .tryCreate:
            return "wand.and.stars"
        }
    }
}
