import XCTest
@testable import NokcanduCore

final class HelperProfilesTests: XCTestCase {
    var base: URL!
    var contents: URL { base.appendingPathComponent("Game.app/Contents") }

    override func setUpWithError() throws {
        base = FileManager.default.temporaryDirectory.appendingPathComponent("helperprofiles-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: contents.appendingPathComponent("SharedSupport/nokcandu"), withIntermediateDirectories: true)
        // Tests use their own support folder: no everywhere profile unless a test writes one.
        try? FileManager.default.removeItem(at: HelperProfiles.everywhereFile)
        try? FileManager.default.removeItem(at: HelperProfiles.everywhereMapFile)
    }
    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: base)
        try? FileManager.default.removeItem(at: HelperProfiles.everywhereFile)
        try? FileManager.default.removeItem(at: HelperProfiles.everywhereMapFile)
    }

    func testAGameAppsOwnMapIsStillReadAndCanBeTurnedOffForTheDriver() throws {
        XCTAssertFalse(HelperProfiles.inUse(contents: contents))
        XCTAssertFalse(HelperProfiles.driverInUse(contents: contents))
        try Data("nokpad 1\npresent ds4\nbind 0 a press=key:12\n".utf8).write(to: HelperProfiles.mapFile(contents))
        XCTAssertTrue(HelperProfiles.driverInUse(contents: contents))
        XCTAssertEqual(HelperProfiles.presentedController(contents: contents), .dualShock4)
        XCTAssertEqual(Controllers.effective(.native, contents: contents), .xbox, "an imitated controller needs Wine's SDL route")
        try Data().write(to: contents.appendingPathComponent("SharedSupport/nokcandu/pad-driver-off"))
        XCTAssertFalse(HelperProfiles.driverInUse(contents: contents))
        XCTAssertNil(HelperProfiles.presentedController(contents: contents))
    }

    func testNokcandusProfileUsedEverywhereWinsOverTheGamesOwn() throws {
        try Data("nokpad 1\npresent switchpro\n".utf8).write(to: HelperProfiles.mapFile(contents))
        try NokPaths.ensure(NokPaths.support)
        try Data("abc\n".utf8).write(to: HelperProfiles.everywhereFile)
        try Data("nokpad 1\npresent xbox\n".utf8).write(to: HelperProfiles.everywhereMapFile)
        XCTAssertEqual(HelperProfiles.presentedController(contents: contents), .xbox)
        try FileManager.default.removeItem(at: HelperProfiles.mapFile(contents))
        XCTAssertTrue(HelperProfiles.driverInUse(contents: contents), "Nokcandu's everywhere profile alone needs the driver")
        XCTAssertEqual(Controllers.effective(.automatic, contents: contents), .xbox)
    }

    func testProfileEnvironmentsLoadTheHelperInWindowsBackgroundProcesses() throws {
        let nok = contents.appendingPathComponent("SharedSupport/nokcandu"), prefix = contents.appendingPathComponent("SharedSupport/prefix")
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
        try Data().write(to: nok.appendingPathComponent("nokcandu-rawmouse.dylib"))
        let user = prefix.appendingPathComponent("user.reg")
        try Data("WINE REGISTRY Version 2\n\n[Environment] 1792876383\n#time=1\n\"TEMP\"=\"C:\\\\temp\"\n".utf8).write(to: user)
        XCTAssertFalse(HelperProfiles.ensureDriverHelper(contents: contents))          // no profile: nothing
        try Data("nokpad 1\n".utf8).write(to: HelperProfiles.mapFile(contents))
        XCTAssertTrue(HelperProfiles.ensureDriverHelper(contents: contents))
        let text = try String(contentsOf: user, encoding: .utf8)
        XCTAssertTrue(text.contains("\"DYLD_INSERT_LIBRARIES\"=\""))
        XCTAssertTrue(text.contains("nokcandu-rawmouse.dylib\""))
        XCTAssertTrue(text.contains("\"TEMP\""))
        XCTAssertFalse(HelperProfiles.ensureDriverHelper(contents: contents))          // once
    }
}

final class NetworkSteadyTests: XCTestCase {
    func testHelperScriptAndPlistAreValid() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("netsteady-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let s = dir.appendingPathComponent("s.sh"), p = dir.appendingPathComponent("p.plist")
        try Data(NetworkSteady.scriptText(flag: "/Users/x/Library/Application Support/Nokcandu/it's here").utf8).write(to: s)
        try Data(NetworkSteady.plistText().utf8).write(to: p)
        XCTAssertTrue(try Shell.run("/bin/bash", ["-n", s.path]).ok)
        XCTAssertTrue(try Shell.run("/usr/bin/plutil", ["-lint", p.path]).ok)
    }
}
