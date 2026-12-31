import Foundation

/// Nokcandu-Launcher has its own bundle identifier, so macOS gives it a fresh, empty preferences domain. On its first
/// launch it copies the game settings someone already chose in Nokcandu 0.16 (the same app before the split), so
/// sort order, categories, favourites, the default engine and the like carry over. It only adds what Nokcandu-Launcher
/// hasn't set itself, never changes Nokcandu's own preferences, and runs once.
public enum PreferencesImport {
    public static let nokcanduDomain = "io.github.seastwood.nokcandu"
    public static let doneKey = "preferencesImportedFromNokcandu.v1"

    /// Nokcandu's choices that don't describe Nokcandu-Launcher: its sections and tabs, its update and What's New state.
    static let skipped: Set<String> = [
        AppFeatures.defaultsKey, "sidebarTab", "settingsTab", "whatsNewSeen", "welcomeDone",
        "availableAppUpdate.v1", "lastAppUpdateCheck",
    ]

    /// Copies `old` into `into` once. Returns the keys copied.
    @discardableResult
    public static func run(old: [String: Any]?, into defaults: UserDefaults) -> [String] {
        guard !defaults.bool(forKey: doneKey) else { return [] }
        defer { defaults.set(true, forKey: doneKey) }
        guard let old, !old.isEmpty else { return [] }
        let existing = defaults.dictionaryRepresentation()
        var copied: [String] = []
        for (key, value) in old where !skipped.contains(key) && !key.hasPrefix("NS") && !key.hasPrefix("Apple") && existing[key] == nil {
            defaults.set(value, forKey: key); copied.append(key)
        }
        // Someone who finished Nokcandu's welcome with Games shown has nothing new to set up. A Nokcandu 0.16
        // without a saved feature list showed every section, Games included.
        if old["welcomeDone"] as? Bool == true, existing["welcomeDone"] == nil {
            let features = old[AppFeatures.defaultsKey] as? [String]
            if features == nil || features?.contains(AppFeature.games.rawValue) == true {
                defaults.set(true, forKey: "welcomeDone"); copied.append("welcomeDone")
            }
        }
        return copied.sorted()
    }

    /// At launch: from Nokcandu's preferences on this Mac, if there are any.
    public static func runAtLaunch() {
        guard Bundle.main.bundleIdentifier != nokcanduDomain else { return }
        run(old: UserDefaults.standard.persistentDomain(forName: nokcanduDomain), into: .standard)
    }
}
