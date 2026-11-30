//
//  GameDirectorTests.swift
//  NetrekServerLibTests
//
//  The hook a game that is not the classic multiplayer game uses, such as
//  a training mission (SSS-335). The server calls its director at fixed
//  moments; with no director it is the classic server, as before.
//

import XCTest
@testable import NetrekServerLib

final class GameDirectorTests: GameTestCase {

    // MARK: - The once-a-second turn

    func testDirector_GetsATurnOnceASecond() {
        let director = FakeDirector()
        startGame(director: director)
        runSeconds(3)
        XCTAssertEqual(director.secondTicks, [20, 40, 60])
    }

    func testDirector_TurnComesAfterEveryPlayersOwnSecond() {
        let director = FakeDirector()
        startGame(director: director)
        var order: [String] = []
        let slot = universe.players.last { $0.status == .free }!
        let robot = PlacedRobot(player: slot, universe: universe)
        robot.onSecond = { order.append("robot") }
        slot.robotConnected(robot: robot)
        director.onSecond = { order.append("director") }

        runSeconds(2)

        XCTAssertEqual(order, ["robot", "director", "robot", "director"])
    }

    func testNoDirector_TheEmpireFillAddsRobots() {
        startGame()
        runSeconds(3)
        XCTAssertEqual(robots.count, 3, "the empire fill adds one robot a second")
    }

    func testDirector_TheFillDoesNotRun() {
        startGame(director: FakeDirector())
        runSeconds(3)
        XCTAssertEqual(robots.count, 0)
    }

    func testFillOff_NoRobotsAndNoDirector() {
        universe.robotController.fillsEmptySlots = false
        startGame()
        runSeconds(3)
        XCTAssertEqual(robots.count, 0)
        XCTAssertNil(universe.director)
    }

    // MARK: - Kills and deliveries

    func testAKill_IsReportedWithTheAttacker() {
        let director = FakeDirector()
        startGame(director: director)
        let target = enemy()

        target.impact(damage: 999, attacker: human, whyDead: .torpedo)

        XCTAssertEqual(director.destroyed.count, 1)
        XCTAssertTrue(director.destroyed.first?.player === target)
        XCTAssertTrue(director.destroyed.first?.attacker === human)
    }

    func testADeathWithNoAttacker_IsReported() {
        let director = FakeDirector()
        startGame(director: director)

        human.impact(damage: 999, attacker: nil, whyDead: .planet)

        XCTAssertEqual(director.destroyed.count, 1)
        XCTAssertTrue(director.destroyed.first?.player === human)
        XCTAssertNil(director.destroyed.first?.attacker)
    }

    func testDamageThatDoesNotDestroy_IsNotReported() {
        let director = FakeDirector()
        startGame(director: director)
        human.impact(damage: 1, attacker: enemy(), whyDead: .torpedo)
        XCTAssertTrue(director.destroyed.isEmpty)
    }

    func testAnArmyBeamedOntoAPlanetOfYourTeam_IsADelivery() {
        let director = FakeDirector()
        startGame(director: director)
        let earth = universe.planets[0]
        XCTAssertEqual(earth.team, human.team)

        earth.beamDownArmy(player: human)

        XCTAssertEqual(director.delivered.count, 1)
        XCTAssertTrue(director.delivered.first?.player === human)
        XCTAssertEqual(director.delivered.first?.planetID, 0)
    }

    func testAnArmyBeamedOntoAnEnemyPlanet_IsNotADelivery() {
        let director = FakeDirector()
        startGame(director: director)
        let rome = universe.planets[10]
        XCTAssertNotEqual(rome.team, human.team)

        rome.beamDownArmy(player: human)

        XCTAssertTrue(director.delivered.isEmpty)
    }

    // MARK: - Where ships launch

    func testStartPlanet_TheHumanLaunchesNearIt() {
        let director = FakeDirector()
        director.playerStartPlanet = 18   // Indi, far from Earth
        startGame(director: director)
        let indi = universe.planets[18]
        XCTAssertLessThan(abs(human.positionX - indi.positionX), 3000)
        XCTAssertLessThan(abs(human.positionY - indi.positionY), 3000)
    }

    func testNoStartPlanet_TheHumanLaunchesNearTheHomeworld() {
        startGame(director: FakeDirector())
        let earth = universe.planets[0]
        XCTAssertLessThan(abs(human.positionX - earth.positionX), 9000)
        XCTAssertLessThan(abs(human.positionY - earth.positionY), 9000)
    }

    func testStartPlanet_IsNotForRobots() {
        let director = FakeDirector()
        director.playerStartPlanet = 39   // Antares, in Orion space
        startGame(director: director)
        let slot = universe.players.last { $0.status == .free }!
        let robot = RobotModel1(player: slot, universe: universe)
        slot.robotConnected(robot: robot)
        slot.homeworld = universe.planets[0]   // Earth, far from Antares
        slot.receivedCpLogin(name: "robot", robot: true, password: "", userinfo: robot.userinfo)

        XCTAssertTrue(slot.receivedCpOutfit(team: .federation, ship: .cruiser))

        let earth = universe.planets[0], antares = universe.planets[39]
        XCTAssertGreaterThan(NetrekMath.distance(earth, antares), 30_000, "the test needs them far apart")
        XCTAssertLessThan(abs(slot.positionX - earth.positionX), 9000)
        XCTAssertLessThan(abs(slot.positionY - earth.positionY), 9000)
        XCTAssertGreaterThan(NetrekMath.distance(slot, antares), 10_000)
    }

    func testStartPlanet_TheHumanFliesAgainNearItAfterADeath() {
        let director = FakeDirector()
        director.playerStartPlanet = 18   // Indi
        startGame(director: director)
        human.positionX = 90_000          // far from Indi when it dies
        human.positionY = 90_000

        human.impact(damage: 999, attacker: nil, whyDead: .planet)
        XCTAssertEqual(human.status, .explode)
        runRealSeconds(3.5)

        let indi = universe.planets[18]
        XCTAssertEqual(human.status, .alive)
        XCTAssertLessThan(abs(human.positionX - indi.positionX), 3000)
        XCTAssertLessThan(abs(human.positionY - indi.positionY), 3000)
    }

    func testARobotWithAnEntryPosition_LaunchesThere() {
        startGame(director: FakeDirector())
        let slot = universe.players.last { $0.status == .free }!
        let robot = PlacedRobot(player: slot, universe: universe)
        robot.entry = Location(positionX: 12_345, positionY: 67_890)
        slot.robotConnected(robot: robot)
        slot.receivedCpLogin(name: "placed", robot: true, password: "", userinfo: robot.userinfo)

        XCTAssertTrue(slot.receivedCpOutfit(team: .roman, ship: .cruiser))

        XCTAssertEqual(slot.positionX, 12_345)
        XCTAssertEqual(slot.positionY, 67_890)
    }

    func testAClassicRobot_HasNoEntryPosition() {
        let slot = universe.players.last { $0.status == .free }!
        XCTAssertNil(RobotModel1(player: slot, universe: universe).entryPosition(for: slot))
    }

    // MARK: - What a director changes

    func testStarbase_NeedsKillsWithoutADirector() {
        universe.addPlayer(transport: MockPlayerTransport(), remoteAddress: "test")
        human = universe.players.first { $0.status != .free }
        human.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertFalse(human.receivedCpOutfit(team: .federation, ship: .starbase))
    }

    func testStarbase_LaunchesWithADirector() {
        startGame(ship: .starbase, director: FakeDirector())
        XCTAssertEqual(human.ship, .starbase)
    }

    func testAdmiraltyLine_OnlyWithoutADirector() {
        let classic = startGame()
        XCTAssertTrue(messages(classic).contains { $0.hasPrefix("Admiralty") })

        setUp()
        let directed = startGame(director: FakeDirector())
        XCTAssertFalse(messages(directed).contains { $0.hasPrefix("Admiralty") })
    }

    func testStatsReport_OnlyWithoutADirector() {
        let classic = startGame()
        human.statsReport()
        XCTAssertTrue(messages(classic).contains { $0.hasPrefix("T Hours") })

        setUp()
        let directed = startGame(director: FakeDirector())
        human.statsReport()
        XCTAssertFalse(messages(directed).contains { $0.hasPrefix("T Hours") })
    }

    func testIdleHuman_IsGhostbustedOnlyWithoutADirector() {
        startGame()
        human.lastReceivedNetwork = .distantPast
        human.minuteTimerFired()
        XCTAssertEqual(human.status, .free, "the classic server ghostbusts an idle human")

        setUp()
        startGame(director: FakeDirector())
        human.lastReceivedNetwork = .distantPast
        human.minuteTimerFired()
        XCTAssertEqual(human.status, .alive)
    }

    // MARK: - After a death

    func testDeadHuman_WhileTheDirectorIsActive_FliesAgainInTheSameShip() {
        startGame(ship: .destroyer, director: FakeDirector())
        human.impact(damage: 999, attacker: nil, whyDead: .planet)
        XCTAssertEqual(human.status, .explode, "the ship must die first")
        runRealSeconds(3.5)
        XCTAssertEqual(human.status, .alive)
        XCTAssertEqual(human.ship, .destroyer)
    }

    func testDeadHuman_OnceTheDirectorIsDone_ChoosesAShip() {
        let director = FakeDirector()
        director.isActive = false
        startGame(director: director)
        human.impact(damage: 999, attacker: nil, whyDead: .planet)
        runRealSeconds(3.5)
        XCTAssertEqual(human.status, .outfit)
    }

    func testDeadHuman_WithoutADirector_ChoosesAShip() {
        universe.robotController.fillsEmptySlots = false
        startGame()
        human.impact(damage: 999, attacker: nil, whyDead: .planet)
        runRealSeconds(3.5)
        XCTAssertEqual(human.status, .outfit)
    }

    // MARK: - Leaving

    /// A robot the empire fill removes, and a human who leaves, are
    /// announced. (Mission robots leave quietly; see the mission tests in ParallaxMissions.)
    func testClassicRobotAndHuman_AnnounceDisconnect() {
        let transport = startGame()
        universe.robotController.addRobot()
        universe.robotController.deleteRobot()
        XCTAssertEqual(messages(transport).filter { $0.contains("disconnected") }.count, 1)

        universe.addPlayer(transport: MockPlayerTransport(), remoteAddress: "test2")
        let other = universe.players.first { $0.status != .free && $0 !== human && $0.robot == nil }!
        other.disconnected()
        XCTAssertEqual(messages(transport).filter { $0.contains("disconnected") }.count, 2)
    }

    // MARK: - A universe that is no longer current (SSS-212)

    /// An earlier universe whose timer kept running would run its empire
    /// fill, which works on the global `universe`, into the live game. The
    /// live game here has no director and its own fill off, so only the
    /// stale universe's fill could add a robot; the guard at the top of
    /// `timerFired()` is what stops it.
    func testAStaleUniverse_CannotAddRobotsToTheLiveGame() {
        let stale = universe
        universe = Universe()
        universe.timer?.invalidate()
        universe.robotController.fillsEmptySlots = false
        startGame()
        XCTAssertNil(universe.director)
        runSeconds(2)

        for _ in 0..<(10 * Int(stale.updatesPerSecond)) {
            stale.timerFired()
        }

        XCTAssertEqual(robots.count, 0)
    }

    func testAStaleUniverse_StopsItsOwnTimer() {
        let stale = Universe()        // not the current universe
        XCTAssertNotNil(stale.timer)

        stale.timerFired()

        XCTAssertFalse(stale.timer?.isValid ?? false)
    }
}
