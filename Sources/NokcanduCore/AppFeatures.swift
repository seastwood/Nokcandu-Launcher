import Foundation

/// The app's sections. Nokcandu-Launcher has one, Games: controller remapping and streaming are Nokcandu's (see
/// docs/launcher-connection.md). Saved choices from Nokcandu 0.16 ("profiles", "streams") are ignored.
public enum AppFeature: String, CaseIterable, Identifiable, Codable {
    case games
    public var id: String { rawValue }
    public var title: String { "Games" }
    public var symbol: String { "square.stack.3d.up" }
    public var detail: String {
        "Install and manage Windows and Mac games, stores and Wine engines. For the best experience running Windows games, CodeWeavers' CrossOver is recommended."
    }
}

extension AppFeature {
    /// Games (Windows games through Wine) is experimental.
    public var isExperimental: Bool { true }
    public var stability: String { "Experimental" }
}

public struct AppFeatures: Equatable {
    public static let defaultsKey = "enabledFeatures.v1"
    public var enabled: Set<AppFeature>
    public init(enabled: Set<AppFeature> = Set(AppFeature.allCases)) { self.enabled = enabled }
    /// Games is always on: it is the whole app. A saved list (from Nokcandu, whose other sections are gone here)
    /// doesn't hide it.
    public init(defaults: UserDefaults) { enabled = Set(AppFeature.allCases) }
    public func contains(_ feature: AppFeature) -> Bool { enabled.contains(feature) }
    public var visible: [AppFeature] { AppFeature.allCases.filter(contains) }
    public func selection(_ requested: AppFeature) -> AppFeature? { contains(requested) ? requested : visible.first }
    public func save(to defaults: UserDefaults) { defaults.set(visible.map(\.rawValue), forKey: Self.defaultsKey) }
    public static var current: Self { Self(defaults: .standard) }
}
