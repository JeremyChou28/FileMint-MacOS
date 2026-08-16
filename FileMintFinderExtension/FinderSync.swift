import Cocoa
import FinderSync
import OSLog

final class FinderSync: FIFinderSync {
    private let controller = FIFinderSyncController.default()
    private let logger = Logger(
        subsystem: "com.jianpingzhou.FileMint",
        category: "FinderExtension"
    )
    private var templates: [FileMintTemplate] = []
    private var settings = FileMintSettings.default
    private var templateIDsByMenuTitle: [String: UUID] = [:]

    override init() {
        super.init()
        reloadConfiguration()

        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(configurationDidChange),
            name: Notification.Name(FileMintConstants.configurationDidChangeNotification),
            object: FileMintConstants.configurationNotificationObject
        )
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        reloadConfiguration()
        templateIDsByMenuTitle.removeAll(keepingCapacity: true)

        let menu = NSMenu(title: "FileMint")
        let terminalItem = NSMenuItem(
            title: "Open Terminal Here",
            action: #selector(openTerminalHere(_:)),
            keyEquivalent: ""
        )
        terminalItem.target = self
        terminalItem.image = NSImage(systemSymbolName: "terminal", accessibilityDescription: "Terminal")
        menu.addItem(terminalItem)

        let rootItem = NSMenuItem(title: "New File with FileMint", action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: "New File with FileMint")

        let visibleTemplates = templates.finderVisibleTemplates
        if visibleTemplates.isEmpty {
            let item = NSMenuItem(title: "No enabled templates", action: nil, keyEquivalent: "")
            item.isEnabled = false
            submenu.addItem(item)
        } else {
            for template in visibleTemplates.prefix(24) {
                let menuTitle = uniqueMenuTitle(for: template)
                let item = NSMenuItem(
                    title: menuTitle,
                    action: #selector(createFileFromTemplate(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                templateIDsByMenuTitle[menuTitle] = template.id
                submenu.addItem(item)
            }
        }

        let customItem = NSMenuItem(
            title: "Custom Extension...",
            action: #selector(createCustomFile(_:)),
            keyEquivalent: ""
        )
        customItem.target = self
        submenu.addItem(customItem)

        let settingsItem = NSMenuItem(
            title: "Open FileMint...",
            action: #selector(openContainingApp(_:)),
            keyEquivalent: ""
        )
        settingsItem.target = self
        submenu.addItem(settingsItem)

        menu.addItem(rootItem)
        menu.setSubmenu(submenu, for: rootItem)
        return menu
    }

    @objc private func configurationDidChange(_ notification: Notification) {
        FileMintDataStore.applyConfigurationChange(from: notification)
        reloadConfiguration()
    }

    @objc private func createFileFromTemplate(_ sender: NSMenuItem) {
        guard let templateID = templateIDsByMenuTitle[sender.title],
              let requestURL = createRequestURL(
                templateID: templateID,
                folderURL: targetFolderURL()
              )
        else {
            logger.error("Ignoring create action for unknown menu title: \(sender.title, privacy: .public)")
            return
        }

        logger.info("Requesting template creation")
        openURLUsingExtensionContext(requestURL)
    }

    @objc private func createCustomFile(_ sender: NSMenuItem) {
        guard let requestURL = customRequestURL(folderURL: targetFolderURL()) else {
            logger.error("Ignoring custom create action because its request URL could not be built")
            return
        }

        logger.info("Requesting custom file creation")
        openURLUsingExtensionContext(requestURL)
    }

    @objc private func openTerminalHere(_ sender: NSMenuItem) {
        guard let requestURL = terminalRequestURL(folderURL: targetFolderURL()) else {
            logger.error("Ignoring terminal action because its request URL could not be built")
            return
        }

        logger.info("Requesting Terminal at folder")
        openURLUsingExtensionContext(requestURL)
    }

    @objc private func openContainingApp(_ sender: NSMenuItem) {
        guard let url = URL(string: "filemint://settings") else {
            return
        }

        openURLUsingExtensionContext(url)
    }

    private func reloadConfiguration() {
        templates = FileMintDataStore.loadTemplates()
        settings = FileMintDataStore.loadSettings()

        controller.directoryURLs = finderMonitorDirectoryURLs(from: settings.monitoredFolderPaths)
    }

    private func targetFolderURL() -> URL? {
        if let targetedURL = controller.targetedURL() {
            return folderURL(for: targetedURL)
        }

        if let selectedURL = controller.selectedItemURLs()?.first {
            return folderURL(for: selectedURL)
        }

        return nil
    }

    private func uniqueMenuTitle(for template: FileMintTemplate) -> String {
        let baseTitle = "\(template.title) \(template.displayExtension)"
        var menuTitle = baseTitle
        var suffix = 2

        while templateIDsByMenuTitle[menuTitle] != nil {
            menuTitle = "\(baseTitle) (\(suffix))"
            suffix += 1
        }

        return menuTitle
    }

    private func folderURL(for url: URL) -> URL {
        if url.hasDirectoryPath {
            return url
        }

        do {
            let values = try url.resourceValues(forKeys: [.isDirectoryKey])
            if values.isDirectory == true {
                return url
            }
        } catch {
            return url.deletingLastPathComponent()
        }

        return url.deletingLastPathComponent()
    }

    private func createRequestURL(templateID: UUID, folderURL: URL?) -> URL? {
        var components = URLComponents()
        components.scheme = "filemint"
        components.host = "create"
        components.queryItems = [URLQueryItem(name: "template", value: templateID.uuidString)]
        if let folderURL {
            components.queryItems?.append(
                URLQueryItem(name: "folder", value: folderURL.standardizedFileURL.path)
            )
        }

        return components.url
    }

    private func terminalRequestURL(folderURL: URL?) -> URL? {
        var components = URLComponents()
        components.scheme = "filemint"
        components.host = "terminal"
        if let folderURL {
            components.queryItems = [
                URLQueryItem(name: "folder", value: folderURL.standardizedFileURL.path)
            ]
        }

        return components.url
    }

    private func customRequestURL(folderURL: URL?) -> URL? {
        var components = URLComponents()
        components.scheme = "filemint"
        components.host = "custom"
        if let folderURL {
            components.queryItems = [
                URLQueryItem(name: "folder", value: folderURL.standardizedFileURL.path)
            ]
        }

        return components.url
    }

    private func openURLUsingExtensionContext(_ url: URL) {
        controller.open(url) { [logger] success in
            if success {
                logger.info("Finder accepted the FileMint URL request")
                return
            }

            logger.error("Finder declined the FileMint URL request; trying LaunchServices")
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            NSWorkspace.shared.open(url, configuration: configuration) { _, error in
                if let error {
                    logger.error("LaunchServices could not open FileMint: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    private func finderMonitorDirectoryURLs(from paths: [String]) -> Set<URL> {
        let normalizedPaths = paths
            .filter { !$0.isEmpty }
            .map { URL(fileURLWithPath: NSString(string: $0).expandingTildeInPath).standardizedFileURL.path }

        let monitorURLs = normalizedPaths.flatMap { path -> [URL] in
            path == "/" ? broadFinderMonitorDirectoryURLs() : [URL(fileURLWithPath: path, isDirectory: true)]
        }

        let fallbackURLs = monitorURLs.isEmpty ? broadFinderMonitorDirectoryURLs() : monitorURLs
        return Set(fallbackURLs.map(\.standardizedFileURL))
    }

    private func broadFinderMonitorDirectoryURLs() -> [URL] {
        let fileManager = FileManager.default
        let rootURL = URL(fileURLWithPath: "/", isDirectory: true)
        var urls: [URL] = [
            rootURL,
            fileManager.homeDirectoryForCurrentUser,
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            URL(fileURLWithPath: "/Library", isDirectory: true),
            URL(fileURLWithPath: "/System", isDirectory: true),
            URL(fileURLWithPath: "/Users", isDirectory: true),
            URL(fileURLWithPath: "/Volumes", isDirectory: true),
            URL(fileURLWithPath: "/private", isDirectory: true),
            URL(fileURLWithPath: "/tmp", isDirectory: true)
        ]

        if let rootChildren = try? fileManager.contentsOfDirectory(
            at: rootURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsPackageDescendants]
        ) {
            urls.append(contentsOf: rootChildren.filter { url in
                (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            })
        }

        if let volumeURLs = fileManager.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: []) {
            urls.append(contentsOf: volumeURLs)
        }

        var seenPaths: Set<String> = []
        return urls
            .map(\.standardizedFileURL)
            .filter { url in
                var isDirectory: ObjCBool = false
                guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory),
                      isDirectory.boolValue,
                      !seenPaths.contains(url.path)
                else {
                    return false
                }

                seenPaths.insert(url.path)
                return true
            }
    }
}
