import Foundation

/// The launcher's side of controller profiles. Nokcandu-Launcher doesn't make or edit profiles: Nokcandu (the remapper)
/// publishes them in `~/Library/Application Support/Nokcandu/`, and the helper inside each game app applies them
/// (see docs/launcher-connection.md). What the launcher still needs is to read whether a Windows environment will
/// use one, so it can route its controllers through Wine's SDL driver. Maps a game app already has
/// (`SharedSupport/nokcandu/pad-map`, made by Nokcandu 0.16 and earlier) are left in place and still apply.
public enum HelperProfiles {
    static func folder(_ contents: URL) -> URL { contents.appendingPathComponent("SharedSupport/nokcandu", isDirectory: true) }
    /// A game environment's own compiled profile, if it has one.
    public static func mapFile(_ contents: URL) -> URL { folder(contents).appendingPathComponent("pad-map") }
    /// A shared launcher's per-program routes to its games' own maps.
    static func routesFile(_ host: URL) -> URL { folder(host).appendingPathComponent("pad-map.tsv") }

    /// Nokcandu's "Use a Profile Everywhere": the chosen profile's ID and its compiled map, which games read instead
    /// of their own map while both are there.
    public static var everywhereFile: URL { NokPaths.support.appendingPathComponent("controller-profiles-everywhere") }
    public static var everywhereMapFile: URL { NokPaths.support.appendingPathComponent("controller-profiles-everywhere.map") }
    static var allOffFile: URL { NokPaths.support.appendingPathComponent("controller-profiles-off") }

    /// A profile is being used everywhere (its compiled map is there for games to use instead of their own).
    static var everywhereActive: Bool {
        let fm = FileManager.default
        return fm.fileExists(atPath: everywhereFile.path) && fm.fileExists(atPath: everywhereMapFile.path)
            && !fm.fileExists(atPath: allOffFile.path)
    }

    /// Whether an environment has a profile of its own.
    public static func inUse(contents: URL) -> Bool {
        FileManager.default.fileExists(atPath: mapFile(contents).path) || FileManager.default.fileExists(atPath: routesFile(contents).path)
    }

    /// Whether the helper's controller driver will run a profile in this environment.
    public static func driverInUse(contents: URL) -> Bool {
        !FileManager.default.fileExists(atPath: folder(contents).appendingPathComponent("pad-driver-off").path)
            && (inUse(contents: contents) || everywhereActive)
    }

    /// Whether the profile in use presents its controllers as another controller (a "present" line in its compiled
    /// map), which needs Wine's SDL route rather than the physical device.
    public static func presentsController(contents: URL) -> Bool { presentLine(contents: contents) != nil }

    /// The controller the profile in use presents its controllers as, when the map names a known one.
    public static func presentedController(contents: URL) -> PresentedController? {
        presentLine(contents: contents).flatMap { $0.dropFirst("present ".count).split(separator: " ").first.flatMap { PresentedController(rawValue: String($0)) } }
    }

    static func presentLine(contents: URL) -> Substring? {
        guard driverInUse(contents: contents),
              let text = try? String(contentsOf: everywhereActive ? everywhereMapFile : mapFile(contents), encoding: .utf8) else { return nil }
        return text.split(separator: "\n").first { $0.hasPrefix("present ") }
    }

    /// Wine's controller driver runs in a background Windows process (winedevice.exe), which only loads the helper
    /// when the Windows environment's own settings name it — launchers start their programs with the helper, but not
    /// Windows' background processes. With a profile in use, add it there (environment closed; it takes effect from
    /// its next start). A different value someone put there is left alone.
    @discardableResult
    public static func ensureDriverHelper(contents: URL) -> Bool {
        let helper = contents.appendingPathComponent("SharedSupport/nokcandu/nokcandu-rawmouse.dylib")
        let user = contents.appendingPathComponent("SharedSupport/prefix/user.reg")
        guard driverInUse(contents: contents), FileManager.default.fileExists(atPath: helper.path),
              FileManager.default.fileExists(atPath: user.path) else { return false }
        let text = (try? String(contentsOf: user, encoding: .utf8)) ?? ""
        if text.contains(RegistryText.string(helper.path).dropFirst().dropLast()) { return false }
        guard WineTools.ownedProcesses(contents: contents).isEmpty else { return false }
        return (try? RegistryText.set(user, key: "Environment", name: "DYLD_INSERT_LIBRARIES", value: RegistryText.string(helper.path)) { current in
            current == nil || current?.hasSuffix("nokcandu-rawmouse.dylib") == true
        }) == true
    }
}

/// A controller a profile can present the Mac's controllers as, through the helper's controller driver.
public enum PresentedController: String, Codable, CaseIterable, Sendable {
    case xbox, dualShock4 = "ds4", switchPro = "switchpro"

    public var title: String {
        switch self { case .xbox: "Xbox controller"; case .dualShock4: "DualShock 4"; case .switchPro: "Switch Pro Controller" }
    }
}
