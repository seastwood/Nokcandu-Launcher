import XCTest
@testable import NokcanduCore

final class PreferencesImportTests: XCTestCase {
    func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "nokcanlaunch-import-test-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    func testCopiesGameSettingsOnceWithoutReplacingNokcanlaunchsOwn() throws {
        try withDefaults { d in
            d.set("name", forKey: "librarySort")
            let old: [String: Any] = ["librarySort": "recent", "favoriteGames": ["a", "b"], "sidebarTab": "profiles",
                                      AppFeatures.defaultsKey: ["profiles", "games"], "welcomeDone": true,
                                      "whatsNewSeen": "0.16.12", "NSWindow Frame library": "0 0 10 10"]
            let copied = PreferencesImport.run(old: old, into: d)
            XCTAssertEqual(copied, ["favoriteGames", "welcomeDone"])
            XCTAssertEqual(d.string(forKey: "librarySort"), "name", "Nokcandu-Launcher's own choice stays")
            XCTAssertEqual(d.stringArray(forKey: "favoriteGames"), ["a", "b"])
            XCTAssertNil(d.object(forKey: "sidebarTab")); XCTAssertNil(d.object(forKey: "whatsNewSeen"))
            XCTAssertTrue(d.bool(forKey: "welcomeDone"))
            XCTAssertEqual(PreferencesImport.run(old: ["later": 1], into: d), [], "only once")
            XCTAssertNil(d.object(forKey: "later"))
        }
    }

    func testWelcomeIsShownToSomeoneWhoHadGamesHidden() throws {
        try withDefaults { d in
            PreferencesImport.run(old: ["welcomeDone": true, AppFeatures.defaultsKey: ["profiles", "streams"]], into: d)
            XCTAssertFalse(d.bool(forKey: "welcomeDone"))
            XCTAssertTrue(d.bool(forKey: PreferencesImport.doneKey))
        }
        try withDefaults { d in
            PreferencesImport.run(old: ["welcomeDone": true], into: d)   // 0.16 without a saved list showed everything
            XCTAssertTrue(d.bool(forKey: "welcomeDone"))
        }
    }

    func testNoNokcanduPreferencesStillMarksItDone() throws {
        try withDefaults { d in
            XCTAssertEqual(PreferencesImport.run(old: nil, into: d), [])
            XCTAssertTrue(d.bool(forKey: PreferencesImport.doneKey))
        }
    }
}
