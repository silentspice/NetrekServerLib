import XCTest
@testable import NetrekServerLib
import NetrekWire

final class PacketTests: XCTestCase {

    var testUniverse: Universe!

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        testUniverse = Universe()
    }

    // MARK: - SP_MESSAGE (type 1)

    func testSpMessageLength() {
        let data = MakePacket.spMessage(message: "Hello", from: 255)
        XCTAssertEqual(data.count, 84)
        XCTAssertEqual(data[0], 1)
    }

    func testSpMessageContainsText() {
        let message = "Test message"
        let data = MakePacket.spMessage(message: message, from: 255)
        let messageBytes = data.subdata(in: 4..<84)
        let decoded = String(data: messageBytes, encoding: .ascii)?.trimmingCharacters(in: CharacterSet(charactersIn: "\0"))
        XCTAssertEqual(decoded, message)
    }

    // MARK: - SP_PLAYER_INFO (type 2)

    func testSpPlayerInfoLength() {
        let player = testUniverse.players[0]
        player.team = .federation
        player.ship = .cruiser
        let data = MakePacket.spPlayerInfo(player: player)
        XCTAssertEqual(data.count, 4)
        XCTAssertEqual(data[0], 2)
    }

    // MARK: - SP_KILLS (type 3)

    func testSpKillsLength() {
        let player = testUniverse.players[0]
        let data = MakePacket.spKills(player: player)
        XCTAssertEqual(data.count, 8)
        XCTAssertEqual(data[0], 3)
    }

    // MARK: - SP_PLAYER (type 4)

    func testSpPlayerLength() {
        let player = testUniverse.players[0]
        let data = MakePacket.spPlayer(player: player)
        XCTAssertEqual(data.count, 12)
        XCTAssertEqual(data[0], 4)
    }

    func testSpPlayerEncodesSlot() {
        let player = testUniverse.players[5]
        let data = MakePacket.spPlayer(player: player)
        XCTAssertEqual(data[1], 5)
    }

    // MARK: - SP_TORP_INFO (type 5)

    func testSpTorpInfoLength() {
        let torp = testUniverse.players[0].torpedoes[0]
        let data = MakePacket.spTorpInfo(torpedo: torp)
        XCTAssertEqual(data.count, 8)
        XCTAssertEqual(data[0], 5)
    }

    // MARK: - SP_TORP (type 6)

    func testSpTorpLength() {
        let torp = testUniverse.players[0].torpedoes[0]
        let data = MakePacket.spTorp(torpedo: torp)
        XCTAssertEqual(data.count, 12)
        XCTAssertEqual(data[0], 6)
    }

    // MARK: - SP_LASER (type 7) — 16 bytes

    func testSpLaserLength() {
        let laser = testUniverse.players[0].laser
        let data = MakePacket.spLaser(laser: laser)
        XCTAssertEqual(data.count, 16)
        XCTAssertEqual(data[0], 7)
    }

    // MARK: - SP_PLANET (type 15)

    func testSpPlanetLength() {
        let planet = testUniverse.planets[0]
        let data = MakePacket.spPlanet(planet: planet)
        XCTAssertEqual(data.count, 12)
        XCTAssertEqual(data[0], 15)
    }

    // MARK: - SP_PLANET_LOC (type 26) — 28 bytes

    func testSpPlanetLocLength() {
        let planet = testUniverse.planets[0]
        let data = MakePacket.spPlanetLoc(planet: planet)
        XCTAssertEqual(data.count, 28)
        XCTAssertEqual(data[0], 26)
    }

    // MARK: - SP_FLAGS (type 18)

    func testSpFlagsLength() {
        let player = testUniverse.players[0]
        let data = MakePacket.spFlags(player: player)
        XCTAssertEqual(data.count, 8)
        XCTAssertEqual(data[0], 18)
    }

    // MARK: - SP_PSTATUS (type 20)

    func testSpPlayerStatusLength() {
        let player = testUniverse.players[0]
        let data = MakePacket.spPlayerStatus(player: player)
        XCTAssertEqual(data.count, 4)
        XCTAssertEqual(data[0], 20)
    }

    // MARK: - SP_YOU (type 12)

    func testSpYouLength() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        let data = MakePacket.spYou(player: player)
        XCTAssertEqual(data.count, 32)
        XCTAssertEqual(data[0], 12)
    }

    // MARK: - SP_MASK (type 19)

    func testSpMaskLength() {
        let data = MakePacket.spMask(universe: testUniverse)
        XCTAssertEqual(data.count, 4)
        XCTAssertEqual(data[0], 19)
    }

    // MARK: - SP_LOGIN (type 17) — 104 bytes (includes keymap)

    func testSpLoginLength() {
        let data = MakePacket.spLogin(success: true)
        XCTAssertEqual(data.count, 104)
        XCTAssertEqual(data[0], 17)
    }

    // MARK: - SP_PICKOK (type 16)

    func testSpPickOkLength() {
        let data = MakePacket.spPickOk(true)
        XCTAssertEqual(data.count, 4)
        XCTAssertEqual(data[0], 16)
    }

    // MARK: - CLIENT_PACKET_SIZES consistency

    func testPacketSizesDictionaryExists() {
        XCTAssertFalse(CLIENT_PACKET_SIZES.isEmpty)
    }

    func testPacketSizesContainsCommonTypes() {
        XCTAssertNotNil(CLIENT_PACKET_SIZES[1])  // CP_MESSAGE
        XCTAssertNotNil(CLIENT_PACKET_SIZES[2])  // CP_SPEED
        XCTAssertNotNil(CLIENT_PACKET_SIZES[3])  // CP_DIRECTION
        XCTAssertNotNil(CLIENT_PACKET_SIZES[8])  // CP_LOGIN
        XCTAssertNotNil(CLIENT_PACKET_SIZES[9])  // CP_OUTFIT
    }
}
