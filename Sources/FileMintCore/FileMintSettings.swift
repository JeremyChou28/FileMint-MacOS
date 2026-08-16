import Foundation

public enum FileMintConflictResolution: String, Codable, CaseIterable, Sendable {
    case makeUnique
    case overwrite

    public var title: String {
        switch self {
        case .makeUnique:
            return "Create numbered copy"
        case .overwrite:
            return "Replace existing file"
        }
    }
}

public struct FileMintSettings: Codable, Equatable, Sendable {
    public var defaultBaseName: String
    public var revealAfterCreate: Bool
    public var openAfterCreate: Bool
    public var conflictResolution: FileMintConflictResolution
    public var monitoredFolderPaths: [String]
    public var folderAccessGrants: [FileMintFolderAccessGrant]

    private enum CodingKeys: String, CodingKey {
        case defaultBaseName
        case revealAfterCreate
        case openAfterCreate
        case conflictResolution
        case monitoredFolderPaths
        case folderAccessGrants
    }

    public init(
        defaultBaseName: String = "Untitled",
        revealAfterCreate: Bool = true,
        openAfterCreate: Bool = false,
        conflictResolution: FileMintConflictResolution = .makeUnique,
        monitoredFolderPaths: [String] = ["/"],
        folderAccessGrants: [FileMintFolderAccessGrant] = []
    ) {
        self.defaultBaseName = defaultBaseName
        self.revealAfterCreate = revealAfterCreate
        self.openAfterCreate = openAfterCreate
        self.conflictResolution = conflictResolution
        self.monitoredFolderPaths = monitoredFolderPaths
        self.folderAccessGrants = folderAccessGrants
    }

    public static let `default` = FileMintSettings()

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        defaultBaseName = try container.decodeIfPresent(String.self, forKey: .defaultBaseName)
            ?? FileMintSettings.default.defaultBaseName
        revealAfterCreate = try container.decodeIfPresent(Bool.self, forKey: .revealAfterCreate)
            ?? FileMintSettings.default.revealAfterCreate
        openAfterCreate = try container.decodeIfPresent(Bool.self, forKey: .openAfterCreate)
            ?? FileMintSettings.default.openAfterCreate
        conflictResolution = try container.decodeIfPresent(FileMintConflictResolution.self, forKey: .conflictResolution)
            ?? FileMintSettings.default.conflictResolution
        monitoredFolderPaths = try container.decodeIfPresent([String].self, forKey: .monitoredFolderPaths)
            ?? FileMintSettings.default.monitoredFolderPaths
        folderAccessGrants = try container.decodeIfPresent([FileMintFolderAccessGrant].self, forKey: .folderAccessGrants)
            ?? []
    }
}

public struct FileMintFolderAccessGrant: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var path: String
    public var bookmarkData: Data
    public var createdAt: Date

    public init(id: UUID = UUID(), path: String, bookmarkData: Data, createdAt: Date = Date()) {
        self.id = id
        self.path = path
        self.bookmarkData = bookmarkData
        self.createdAt = createdAt
    }
}

public enum FileMintConstants {
    public static let configurationNotificationObject = "com.jianpingzhou.FileMint.configuration"
    public static let configurationDidChangeNotification = "com.jianpingzhou.FileMint.configurationDidChange"
}
