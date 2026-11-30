import XCTest
@testable import NetrekServerLib

final class CombatTests: XCTestCase {

    var testUniverse: Universe!

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        testUniverse = Universe()
    }

    // MARK: - Torpedo

    func testTorpedoInitiallyFree() {
        let player = testUniverse.players[0]
        for torp in player.torpedoes {
            XCTAssertEqual(torp.state, .free)
        }
    }

    func testTorpedoFireSetsState() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = .federation
        player.positionX = 50000
        player.positionY = 50000

        let torp = player.torpedoes[0]
        torp.fire(player: player, direction: Double.pi / 4)

        XCTAssertEqual(torp.state, .alive)
        XCTAssertEqual(torp.team, .federation)
        XCTAssertEqual(torp.positionX, player.positionX, accuracy: 1.0)
        XCTAssertEqual(torp.positionY, player.positionY, accuracy: 1.0)
    }

    func testTorpedoReset() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = .federation
        player.positionX = 50000
        player.positionY = 50000

        let torp = player.torpedoes[0]
        torp.fire(player: player, direction: 0)
        torp.reset()

        XCTAssertEqual(torp.state, .free)
    }

    func testTorpedoMovesOnUpdate() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = .federation
        player.positionX = 50000
        player.positionY = 50000

        let torp = player.torpedoes[0]
        // In this coordinate system, radian 0 = right (+X)
        torp.fire(player: player, direction: 0)

        let startX = torp.positionX
        torp.updatePosition()

        XCTAssertGreaterThan(torp.positionX, startX, "Torpedo should move right")
    }

    // MARK: - Damage / Impact

    func testImpactWithShieldsUp() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = .federation
        player.receivedCpShield(up: true)
        player.shield = 100.0

        let initialShield = player.shield
        player.impact(damage: 30.0, whyDead: .torpedo)

        XCTAssertLessThan(player.shield, initialShield, "Shield should absorb damage")
    }

    func testImpactWithShieldsDown() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = .federation
        player.receivedCpShield(up: false)

        let initialDamage = player.damage
        player.impact(damage: 30.0, whyDead: .torpedo)

        XCTAssertGreaterThan(player.damage, initialDamage, "Damage should increase with shields down")
    }

    func testLethalDamageCausesExplosion() {
        let player = testUniverse.players[0]
        player.newShip(ship: .scout)
        player.status = .alive
        player.team = .federation
        player.receivedCpShield(up: false)

        // Scout maxDamage is 150 - apply enough to kill
        player.impact(damage: 200.0, whyDead: .torpedo)

        XCTAssertEqual(player.status, .explode)
    }

    // MARK: - Shields

    func testShieldToggle() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive

        player.receivedCpShield(up: true)
        XCTAssertTrue(player.shieldsUp)

        player.receivedCpShield(up: false)
        XCTAssertFalse(player.shieldsUp)
    }

    // MARK: - Cloak

    func testCloakToggle() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive

        player.activateCloak(true)
        XCTAssertTrue(player.cloak)

        player.activateCloak(false)
        XCTAssertFalse(player.cloak)
    }

    func testCloakRequiresAliveStatus() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .dead

        player.activateCloak(true)
        XCTAssertFalse(player.cloak, "Dead players cannot cloak")
    }

    // MARK: - Speed

    func testSpeedSetting() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive

        player.receivedCpSpeed(speed: 5)
        XCTAssertEqual(player.helmSpeed, 5.0)
    }

    // MARK: - Direction

    func testDirectionSetting() {
        let player = testUniverse.players[0]
        player.newShip(ship: .cruiser)
        player.status = .alive

        // Netrek 0 = up = π/2 radians
        player.receivedCpDirection(netrekDirection: 0)
        let expectedRadian = NetrekMath.directionNetrek2Radian(UInt8(0))
        XCTAssertEqual(player.helmDirection, expectedRadian, accuracy: 0.01)
    }
}
