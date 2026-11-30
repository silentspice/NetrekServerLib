//
//  NamedLoginTests.swift
//  NetrekServerLibTests
//
//  A server that keeps no users (the embedded single-player server) lets a
//  named login play under that name with no password and saves nothing.
//  The default server keeps the classic user database (SSS-307).
//

import XCTest
@testable import NetrekServerLib

final class NamedLoginTests: XCTestCase {

    private var directory = ""

    override func setUp() {
        super.setUp()
        directory = NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
    }

    override func tearDown() {
        universe.timer?.invalidate()
        serverConfiguration = ServerConfiguration()
        try? FileManager.default.removeItem(atPath: directory)
        super.tearDown()
    }

    private func start(keepsUsers: Bool) {
        serverConfiguration = ServerConfiguration(gameStyle: .empire, directory: directory,
                                                  motdLines: [], announcesJoins: false,
                                                  announcesLaunch: false, persistsPlanets: false,
                                                  keepsUsers: keepsUsers)
        universe.timer?.invalidate()
        universe = Universe()
        universe.timer?.invalidate()
    }

    private func login(_ name: String, password: String = "") -> (Player, MockPlayerTransport) {
        let transport = MockPlayerTransport()
        universe.addPlayer(transport: transport, remoteAddress: "test")
        let player = universe.players.last { $0.transport === transport }!
        player.receivedCpLogin(name: name, password: password, userinfo: "")
        return (player, transport)
    }

    /// SP_LOGIN (type 17): its accept byte follows the type.
    private func loginAccepted(_ transport: MockPlayerTransport) -> Bool? {
        guard let packet = transport.sentData.last(where: { $0.first == 17 }) else { return nil }
        return packet.dropFirst().first == 1
    }

    private var savedUserFile: Bool {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: directory)) ?? []
        return files.contains(universe.userDatabase.filename)
    }

    func testDefaultServerKeepsUsers() {
        XCTAssertTrue(ServerConfiguration().keepsUsers)
    }

    func testWithoutUsers_ANamedLoginPlaysUnderThatName_AndIsNotSaved() {
        start(keepsUsers: false)
        let (player, transport) = login("Lismond")
        XCTAssertEqual(loginAccepted(transport), true)
        XCTAssertEqual(player.user?.name, "Lismond")
        XCTAssertEqual(player.user?.saveToDatabase, false)
        XCTAssertFalse(universe.userDatabase.users.contains { $0.name == "Lismond" })
        XCTAssertFalse(savedUserFile)
    }

    func testWithoutUsers_TheSameNameNeedsNoPassword_NextTime() {
        start(keepsUsers: false)
        _ = login("Lismond", password: "one")
        start(keepsUsers: false)
        let (player, transport) = login("Lismond", password: "two")
        XCTAssertEqual(loginAccepted(transport), true)
        XCTAssertEqual(player.user?.name, "Lismond")
    }

    func testWithoutUsers_GuestAndNoName_StillGetAGuestNumber() {
        start(keepsUsers: false)
        let (guest, _) = login("guest")
        XCTAssertTrue(guest.user?.name.hasPrefix("guest") ?? false)
        XCTAssertNotEqual(guest.user?.name, "guest")
        let (noName, _) = login("")
        XCTAssertTrue(noName.user?.name.hasPrefix("guest") ?? false)
    }

    func testWithUsers_ANamedLoginIsAddedToTheDatabase() {
        start(keepsUsers: true)
        let (player, transport) = login("Lismond", password: "secret")
        XCTAssertEqual(loginAccepted(transport), true)
        XCTAssertEqual(player.user?.name, "Lismond")
        XCTAssertTrue(universe.userDatabase.users.contains { $0.name == "Lismond" })
    }
}
