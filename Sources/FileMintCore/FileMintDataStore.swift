import Foundation

public enum FileMintDataStore {
    private enum Key {
        static let templates = "templates.v1"
        static let settings = "settings.v1"
    }

    private enum NotificationKey {
        static let templates = "templatesData"
        static let settings = "settingsData"
        static let reset = "reset"
    }

    public static var defaults: UserDefaults {
        .standard
    }

    public static func loadTemplates(defaults: UserDefaults = Self.defaults) -> [FileMintTemplate] {
        guard let data = defaults.data(forKey: Key.templates) else {
            return FileMintDefaultTemplates.all
        }

        do {
            let decoded = try JSONDecoder().decode([FileMintTemplate].self, from: data)
            return mergedWithCurrentBuiltIns(decoded)
        } catch {
            return FileMintDefaultTemplates.all
        }
    }

    public static func saveTemplates(_ templates: [FileMintTemplate], defaults: UserDefaults = Self.defaults) throws {
        let data = try JSONEncoder().encode(templates)
        defaults.set(data, forKey: Key.templates)
        if defaults === Self.defaults {
            notifyConfigurationChanged(userInfo: [NotificationKey.templates: data])
        }
    }

    public static func loadSettings(defaults: UserDefaults = Self.defaults) -> FileMintSettings {
        guard let data = defaults.data(forKey: Key.settings) else {
            return .default
        }

        do {
            var settings = try JSONDecoder().decode(FileMintSettings.self, from: data)
            settings.monitoredFolderPaths = normalizedFolderPaths(settings.monitoredFolderPaths)
            if settings.monitoredFolderPaths.isEmpty {
                settings.monitoredFolderPaths = FileMintSettings.default.monitoredFolderPaths
            }
            return settings
        } catch {
            return .default
        }
    }

    public static func saveSettings(_ settings: FileMintSettings, defaults: UserDefaults = Self.defaults) throws {
        var cleaned = settings
        cleaned.defaultBaseName = FilenamePolicy.safeBaseName(settings.defaultBaseName)
        cleaned.monitoredFolderPaths = normalizedFolderPaths(settings.monitoredFolderPaths)
        cleaned.folderAccessGrants = deduplicatedGrants(settings.folderAccessGrants)

        let data = try JSONEncoder().encode(cleaned)
        defaults.set(data, forKey: Key.settings)
        if defaults === Self.defaults {
            notifyConfigurationChanged(userInfo: [NotificationKey.settings: data])
        }
    }

    public static func reset(defaults: UserDefaults = Self.defaults) {
        defaults.removeObject(forKey: Key.templates)
        defaults.removeObject(forKey: Key.settings)
        if defaults === Self.defaults {
            notifyConfigurationChanged(userInfo: [NotificationKey.reset: true])
        }
    }

    public static func broadcastConfiguration(
        templates: [FileMintTemplate],
        settings: FileMintSettings
    ) {
        guard let templatesData = try? JSONEncoder().encode(templates),
              let settingsData = try? JSONEncoder().encode(settings)
        else {
            return
        }

        notifyConfigurationChanged(userInfo: [
            NotificationKey.templates: templatesData,
            NotificationKey.settings: settingsData
        ])
    }

    @discardableResult
    public static func applyConfigurationChange(
        from notification: Notification,
        defaults: UserDefaults = Self.defaults
    ) -> Bool {
        guard notification.name.rawValue == FileMintConstants.configurationDidChangeNotification,
              notification.object as? String == FileMintConstants.configurationNotificationObject,
              let userInfo = notification.userInfo
        else {
            return false
        }

        if userInfo[NotificationKey.reset] as? Bool == true {
            defaults.removeObject(forKey: Key.templates)
            defaults.removeObject(forKey: Key.settings)
            return true
        }

        var changed = false
        if let templatesData = userInfo[NotificationKey.templates] as? Data {
            defaults.set(templatesData, forKey: Key.templates)
            changed = true
        }
        if let settingsData = userInfo[NotificationKey.settings] as? Data {
            defaults.set(settingsData, forKey: Key.settings)
            changed = true
        }
        return changed
    }

    private static func notifyConfigurationChanged(userInfo: [String: Any]) {
        DistributedNotificationCenter.default().postNotificationName(
            Notification.Name(FileMintConstants.configurationDidChangeNotification),
            object: FileMintConstants.configurationNotificationObject,
            userInfo: userInfo,
            deliverImmediately: true
        )
    }

    private static func mergedWithCurrentBuiltIns(_ saved: [FileMintTemplate]) -> [FileMintTemplate] {
        let builtInIDs = Set(FileMintDefaultTemplates.all.map(\.id))
        let savedIDs = Set(saved.map(\.id))
        let missingBuiltIns = FileMintDefaultTemplates.all.filter { !savedIDs.contains($0.id) }
        let cleanedSaved = saved.map { template in
            var copy = template
            copy.fileExtension = FileExtensionValidator.normalized(template.fileExtension)
            copy.isBuiltIn = builtInIDs.contains(template.id)
            return copy
        }

        return (cleanedSaved + missingBuiltIns).sorted { lhs, rhs in
            if lhs.sortIndex != rhs.sortIndex {
                return lhs.sortIndex < rhs.sortIndex
            }
            return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
        }
    }

    private static func normalizedFolderPaths(_ paths: [String]) -> [String] {
        let normalized = paths
            .map { NSString(string: $0).expandingTildeInPath }
            .map { URL(fileURLWithPath: $0).standardizedFileURL.path }
            .filter { !$0.isEmpty }

        return Array(NSOrderedSet(array: normalized)) as? [String] ?? normalized
    }

    private static func deduplicatedGrants(_ grants: [FileMintFolderAccessGrant]) -> [FileMintFolderAccessGrant] {
        var seen: Set<String> = []
        var result: [FileMintFolderAccessGrant] = []

        for grant in grants {
            let path = URL(fileURLWithPath: grant.path).standardizedFileURL.path
            guard !path.isEmpty, !seen.contains(path) else {
                continue
            }

            seen.insert(path)
            var copy = grant
            copy.path = path
            result.append(copy)
        }

        return result
    }
}
