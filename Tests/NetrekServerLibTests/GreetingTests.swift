//
//  GreetingTests.swift
//  NetrekServerLibTests
//
//  The MOTD sent on connect, the "joined game in slot" message sent on
//  login and the "Launching ship" message sent on outfit can each be
//  turned off, so single-player missions start quietly. The defaults keep
//  the classic greeting (SSS-241).
//

import XCTest
@testable import NetrekServerLib

final class GreetingTests: XCTestCase {

    // The default greeting names no contact address (SSS-337): the old one was
    // the original author's, whose company has closed.
    static let defaultMotd = "Experimental Swift Netrek Server version 0.5-alpha"

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(gameStyle: .empire,
                                                  directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(atPath: serverConfiguration.directory,
                                                 withIntermediateDirectories: true)
        universe.timer?.invalidate()
        universe = Universe()
        universe.timer?.invalidate()
    }

    override func tearDown() {
        universe.timer?.invalidate()
        serverConfiguration = ServerConfiguration()
        super.tearDown()
    }

    // MARK: - Helpers

    /// Connects a player through the universe, as the host does.
    @discardableResult
    private func connect() -> (Player, MockPlayerTransport) {
        let transport = MockPlayerTransport()
        universe.addPlayer(transport: transport, remoteAddress: "test")
        let player = universe.players.last { $0.transport === transport }!
        return (player, transport)
    }

    /// The text of a packet's 80-byte string field, up to the first NUL.
    private func text(_ data: Data) -> String {
        let bytes = data.dropFirst(4).prefix { $0 != 0 }
        return String(decoding: bytes, as: UTF8.self)
    }

    private func motds(_ transport: MockPlayerTransport) -> [String] {
        transport.sentData.filter { $0.first == 11 }.map(text)
    }

    private func messages(_ transport: MockPlayerTransport) -> [String] {
        transport.sentData.filter { $0.first == 1 }.map(text)
    }

    private func spYouCount(_ transport: MockPlayerTransport) -> Int {
        transport.sentData.filter { $0.first == 12 }.count
    }

    private func joinMessages(_ transport: MockPlayerTransport) -> [String] {
        messages(transport).filter { $0.contains("joined game in slot") }
    }

    private func launchMessages(_ transport: MockPlayerTransport) -> [String] {
        messages(transport).filter { $0.hasPrefix("Launching ship from your homeworld") }
    }

    // MARK: - Configuration

    func testDefaultsKeepTheClassicGreeting() {
        let config = ServerConfiguration()
        XCTAssertEqual(config.motdLines, [Self.defaultMotd])
        XCTAssertFalse(config.motdLines.joined().contains("@"), "the default MOTD has no contact address")
        XCTAssertTrue(config.announcesJoins)
        XCTAssertTrue(config.announcesLaunch)
    }

    // MARK: - MOTD

    func testDefaultMotdIsSentOnConnect() {
        let (_, transport) = connect()
        XCTAssertEqual(motds(transport), [Self.defaultMotd])
        XCTAssertEqual(spYouCount(transport), 1)
        // The MOTD comes before SP_YOU, as before.
        XCTAssertEqual(transport.sentData.first?.first, 11)
    }

    func testEmptyMotdLinesSendNoMotdButStillSendSpYou() {
        serverConfiguration.motdLines = []
        let (_, transport) = connect()
        XCTAssertEqual(motds(transport), [])
        XCTAssertEqual(spYouCount(transport), 1)
    }

    func testEachMotdLineIsItsOwnPacketInOrder() {
        serverConfiguration.motdLines = ["Welcome to the academy", "Good hunting"]
        let (_, transport) = connect()
        XCTAssertEqual(motds(transport), ["Welcome to the academy", "Good hunting"])
        XCTAssertEqual(transport.sentData.prefix(2).map { $0.first }, [11, 11])
        XCTAssertEqual(spYouCount(transport), 1)
    }

    // MARK: - Join announcement

    func testJoinIsAnnouncedOnTheGuestPath() {
        let (other, otherTransport) = connect()
        other.receivedCpLogin(name: "veteran", password: "", userinfo: "test")
        let (player, transport) = connect()
        player.receivedCpLogin(name: "guest", password: "", userinfo: "test")
        XCTAssertEqual(joinMessages(transport).count, 1)
        XCTAssertEqual(joinMessages(otherTransport).count, 2)
    }

    func testJoinIsAnnouncedOnTheAccountPath() {
        let (player, transport) = connect()
        player.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertEqual(joinMessages(transport), ["tester joined game in slot \(player.slot.hex)"])
    }

    func testNoJoinAnnouncementOnTheGuestPathWhenOff() {
        serverConfiguration.announcesJoins = false
        let (other, otherTransport) = connect()
        other.receivedCpLogin(name: "veteran", password: "", userinfo: "test")
        let (player, transport) = connect()
        player.receivedCpLogin(name: "guest", password: "", userinfo: "test")
        XCTAssertEqual(joinMessages(transport), [])
        XCTAssertEqual(joinMessages(otherTransport), [])
        // The rest of the login still happens.
        XCTAssertEqual(transport.sentData.filter { $0.first == 17 }.count, 1, "SP_LOGIN")
    }

    func testNoJoinAnnouncementOnTheAccountPathWhenOff() {
        serverConfiguration.announcesJoins = false
        let (player, transport) = connect()
        player.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertEqual(joinMessages(transport), [])
        XCTAssertEqual(transport.sentData.filter { $0.first == 17 }.count, 1, "SP_LOGIN")
        // Other messages are unchanged.
        XCTAssertEqual(messages(transport), ["New user tester added to server user database"])
    }

    // MARK: - Launch announcement

    func testLaunchIsAnnouncedByDefault() {
        let (player, transport) = connect()
        player.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertTrue(player.receivedCpOutfit(team: .federation, ship: .cruiser))
        XCTAssertEqual(launchMessages(transport).count, 1)
    }

    func testNoLaunchAnnouncementWhenOff() {
        serverConfiguration.announcesLaunch = false
        let (player, transport) = connect()
        player.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertTrue(player.receivedCpOutfit(team: .federation, ship: .cruiser))
        XCTAssertEqual(launchMessages(transport), [])
        XCTAssertEqual(player.status, .alive)
    }

    func testAllOffStartsQuietly() {
        serverConfiguration = ServerConfiguration(gameStyle: .empire,
                                                  directory: serverConfiguration.directory,
                                                  motdLines: [],
                                                  announcesJoins: false,
                                                  announcesLaunch: false)
        let (player, transport) = connect()
        player.receivedCpLogin(name: "guest", password: "", userinfo: "test")
        XCTAssertTrue(player.receivedCpOutfit(team: .federation, ship: .cruiser))
        XCTAssertEqual(motds(transport), [])
        XCTAssertEqual(joinMessages(transport), [])
        XCTAssertEqual(launchMessages(transport), [])
        XCTAssertGreaterThanOrEqual(spYouCount(transport), 1)
        // Messages other than the three are unchanged.
        XCTAssertTrue(messages(transport).contains("Admiralty: we expect all sentients to do their duty!"))
    }
}
