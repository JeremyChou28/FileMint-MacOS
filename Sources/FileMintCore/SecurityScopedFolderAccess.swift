import Foundation

public enum SecurityScopedFolderAccess {
    public static var isSandboxed: Bool {
        ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
    }

    public static func makeGrant(for folderURL: URL) throws -> FileMintFolderAccessGrant {
        let standardized = folderURL.standardizedFileURL
        let started = standardized.startAccessingSecurityScopedResource()
        defer {
            if started {
                standardized.stopAccessingSecurityScopedResource()
            }
        }

        let bookmark = try standardized.bookmarkData(
            options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )

        return FileMintFolderAccessGrant(path: standardized.path, bookmarkData: bookmark)
    }

    public static func makeReadWriteGrant(for folderURL: URL) throws -> FileMintFolderAccessGrant {
        let standardized = folderURL.standardizedFileURL
        let started = standardized.startAccessingSecurityScopedResource()
        defer {
            if started {
                standardized.stopAccessingSecurityScopedResource()
            }
        }

        let bookmark = try standardized.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )

        return FileMintFolderAccessGrant(path: standardized.path, bookmarkData: bookmark)
    }

    public static func resolvedURL(for grant: FileMintFolderAccessGrant) -> URL? {
        var isStale = false

        do {
            let url = try URL(
                resolvingBookmarkData: grant.bookmarkData,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            return isStale ? nil : url.standardizedFileURL
        } catch {
            return nil
        }
    }

    public static func scopedAccess(for folderURL: URL, settings: FileMintSettings) -> (() -> Void)? {
        guard isSandboxed else {
            return {}
        }

        let targetPath = folderURL.standardizedFileURL.path

        for grant in settings.folderAccessGrants {
            guard targetPath == grant.path || targetPath.hasPrefix(grant.path.withTrailingSlash) else {
                continue
            }

            guard let grantedURL = resolvedURL(for: grant) else {
                continue
            }

            let started = grantedURL.startAccessingSecurityScopedResource()
            if started {
                return {
                    grantedURL.stopAccessingSecurityScopedResource()
                }
            }
        }

        return nil
    }
}

private extension String {
    var withTrailingSlash: String {
        hasSuffix("/") ? self : "\(self)/"
    }
}
