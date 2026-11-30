import XCTest
@testable import NetrekServerLib

final class RobotTests: XCTestCase {

    var testUniverse: Universe!

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        testUniverse = Universe()
    }

    func testRobotInitialization() {
        let player = testUniverse.players[0]
        let robot = RobotModel1(player: player, universe: testUniverse)
        XCTAssertNotNil(robot.me)
        XCTAssertEqual(robot.userinfo, "RobotMk2")
    }

    func testRobotPreferredShipIsValid() {
        let player = testUniverse.players[0]
        let robot = RobotModel1(player: player, universe: testUniverse)
        let validShips: [ShipType] = [.scout, .destroyer, .cruiser, .battleship]
        XCTAssertTrue(validShips.contains(robot.preferredShip))
    }

    func testNearestFuelPlanet() {
        let player = testUniverse.players[0]
        player.team = .federation
        player.positionX = 50000
        player.positionY = 50000
        let robot = RobotModel1(player: player, universe: testUniverse)

        // Find the nearest federation planet with fuel
        let fuelPlanet = robot.nearestFuelPlanet()

        if let planet = fuelPlanet {
            XCTAssertEqual(planet.team, .federation)
            XCTAssertTrue(planet.fuel, "Nearest fuel planet should have fuel flag")
        }
        // It's possible no fuel planet exists for the team, which is fine
    }

    func testNearestRepairPlanet() {
        let player = testUniverse.players[0]
        player.team = .federation
        player.positionX = 50000
        player.positionY = 50000
        let robot = RobotModel1(player: player, universe: testUniverse)

        let repairPlanet = robot.nearestRepairPlanet()

        if let planet = repairPlanet {
            XCTAssertEqual(planet.team, .federation)
            XCTAssertTrue(planet.repair, "Nearest repair planet should have repair flag")
        }
    }

    func testRobotInitialStrategyIsDogfight() {
        let player = testUniverse.players[0]
        let robot = RobotModel1(player: player, universe: testUniverse)
        XCTAssertEqual(robot.strategy, .dogfight)
    }
}
