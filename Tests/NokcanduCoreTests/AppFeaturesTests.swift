import XCTest
@testable import NokcanduCore

final class AppFeaturesTests: XCTestCase {
    func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "nokcanlaunch-features-test-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    func testGamesIsTheOnlySection() {
        XCTAssertEqual(AppFeature.allCases, [.games])
        XCTAssertEqual(AppFeatures().visible, [.games])
    }

    func testNokcanduFeatureChoicesNeverHideGames() throws {
        try withDefaults { defaults in
            for saved in [[], ["profiles"], ["profiles", "streams"], ["streams", "games"]] {
                defaults.set(saved, forKey: AppFeatures.defaultsKey)
                XCTAssertEqual(AppFeatures(defaults: defaults).visible, [.games], "\(saved)")
                XCTAssertEqual(AppFeatures(defaults: defaults).selection(.games), .games)
            }
        }
    }
}
