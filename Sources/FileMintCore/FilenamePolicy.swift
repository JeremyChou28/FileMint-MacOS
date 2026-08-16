import Foundation

public enum FilenamePolicy {
    public static func safeBaseName(_ rawValue: String) -> String {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let scalars = trimmed.unicodeScalars.map { scalar -> Character in
            if scalar == "/" || scalar == ":" || CharacterSet.controlCharacters.contains(scalar) {
                return "-"
            }
            return Character(scalar)
        }

        let name = String(scalars)
            .trimmingCharacters(in: CharacterSet(charactersIn: ". ").union(.whitespacesAndNewlines))

        return name.isEmpty ? "Untitled" : name
    }

    public static func fileURL(
        in folderURL: URL,
        baseName: String,
        fileExtension: String,
        conflictResolution: FileMintConflictResolution,
        fileManager: FileManager = .default
    ) throws -> URL {
        let safeName = safeBaseName(baseName)
        let normalizedExtension = FileExtensionValidator.normalized(fileExtension)

        guard FileExtensionValidator.isValid(normalizedExtension) else {
            throw FileMintError.invalidFileExtension(fileExtension)
        }

        let candidate = folderURL.appendingPathComponent(safeName).appendingPathExtension(normalizedExtension)

        switch conflictResolution {
        case .overwrite:
            return candidate
        case .makeUnique:
            guard fileManager.fileExists(atPath: candidate.path) else {
                return candidate
            }

            for index in 2...9999 {
                let numberedName = "\(safeName) \(index)"
                let numberedURL = folderURL.appendingPathComponent(numberedName).appendingPathExtension(normalizedExtension)
                if !fileManager.fileExists(atPath: numberedURL.path) {
                    return numberedURL
                }
            }

            throw FileMintError.noAvailableFilename(folderURL)
        }
    }
}

public enum FileMintError: LocalizedError, Equatable {
    case invalidFileExtension(String)
    case folderDoesNotExist(URL)
    case targetIsNotFolder(URL)
    case noAvailableFilename(URL)

    public var errorDescription: String? {
        switch self {
        case .invalidFileExtension(let value):
            return "Invalid file extension: \(value)"
        case .folderDoesNotExist(let url):
            return "Folder does not exist: \(url.path)"
        case .targetIsNotFolder(let url):
            return "Target is not a folder: \(url.path)"
        case .noAvailableFilename(let url):
            return "No available filename in \(url.path)"
        }
    }
}
