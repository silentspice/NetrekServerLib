import XCTest
@testable import NetrekServerLib

/// Beaming armies is a toggle: the same request again stops it. Before,
/// nothing could stop a transporter short of leaving orbit, so Parallax's
/// lit Beam Down button did nothing when tapped.
final class BeamTests: XCTestCase {

    var testUniverse: Universe!
    var player: Player!

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        testUniverse = Universe()
        player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = .federation
        let earth = testUniverse.planets.first { $0.name == "Earth" }!
        earth.armies = 20
        player.orbit = earth
    }

    func testBeamUpAgain_StopsBeamingUp() {
        player.receivedCbBeam(up: true)
        XCTAssertEqual(player.transporter, .beamup)

        player.receivedCbBeam(up: true)
        XCTAssertEqual(player.transporter, .off)
    }

    func testBeamDownAgain_StopsBeamingDown() {
        player.receivedCbBeam(up: false)
        XCTAssertEqual(player.transporter, .beamdown)

        player.receivedCbBeam(up: false)
        XCTAssertEqual(player.transporter, .off)
    }

    func testTheOtherDirection_Switches() {
        player.receivedCbBeam(up: true)
        player.receivedCbBeam(up: false)
        XCTAssertEqual(player.transporter, .beamdown)
    }

    // MARK: - Armies need kills (SSS-276)

    func testBeamUpWithNoKills_SaysToGetAKillFirst() {
        player.kills = 0
        XCTAssertEqual(player.cannotCarryMessage, "Get a kill first: each kill lets you carry 2 armies")

        player.newShip(ship: .assault)
        XCTAssertEqual(player.cannotCarryMessage, "Get a kill first: each kill lets you carry 3 armies")
    }

    func testBeamUpWhenFull_KeepsTheClassicMessage() {
        player.kills = 1
        player.armies = 2
        XCTAssertEqual(player.cannotCarryMessage, "Can only carry 2 armies.  Have 2 on board")
    }

    func testCarryLimit_IsTwoPerKill_ThreeInAnAssault() {
        player.kills = 2
        XCTAssertEqual(player.maxArmies, 4)
        player.newShip(ship: .assault)
        player.kills = 2
        XCTAssertEqual(player.maxArmies, 6)
        player.kills = 10
        XCTAssertEqual(player.maxArmies, 20, "never more than the ship holds")
    }
}
