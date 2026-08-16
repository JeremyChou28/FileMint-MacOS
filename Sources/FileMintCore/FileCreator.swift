import Foundation

public struct CreatedFile: Equatable, Sendable {
    public var url: URL
    public var didReplaceExistingFile: Bool

    public init(url: URL, didReplaceExistingFile: Bool) {
        self.url = url
        self.didReplaceExistingFile = didReplaceExistingFile
    }
}

public final class FileCreator {
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    @discardableResult
    public func createFile(
        from template: FileMintTemplate,
        in folderURL: URL,
        baseName: String,
        conflictResolution: FileMintConflictResolution
    ) throws -> CreatedFile {
        let scoped = folderURL.startAccessingSecurityScopedResource()
        defer {
            if scoped {
                folderURL.stopAccessingSecurityScopedResource()
            }
        }

        try validateFolder(folderURL)

        let safeName = FilenamePolicy.safeBaseName(baseName)
        let targetURL = try FilenamePolicy.fileURL(
            in: folderURL,
            baseName: safeName,
            fileExtension: template.normalizedExtension,
            conflictResolution: conflictResolution,
            fileManager: fileManager
        )

        let existed = fileManager.fileExists(atPath: targetURL.path)
        let data = try payloadData(for: template, baseName: safeName)
        try data.write(to: targetURL, options: [.atomic])

        return CreatedFile(url: targetURL, didReplaceExistingFile: existed)
    }

    private func validateFolder(_ url: URL) throws {
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            throw FileMintError.folderDoesNotExist(url)
        }

        guard isDirectory.boolValue else {
            throw FileMintError.targetIsNotFolder(url)
        }
    }

    private func payloadData(for template: FileMintTemplate, baseName: String) throws -> Data {
        switch template.payloadKind {
        case .empty:
            return Data()
        case .text:
            return Data(template.renderedText(baseName: baseName).utf8)
        case .wordDocument:
            return OfficeDocumentFactory.blankWordDocument()
        case .powerpointPresentation:
            return OfficeDocumentFactory.blankPowerPointPresentation()
        case .excelWorkbook:
            return OfficeDocumentFactory.blankExcelWorkbook()
        }
    }
}
