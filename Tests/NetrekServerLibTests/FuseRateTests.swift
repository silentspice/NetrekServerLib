//
//  FuseRateTests.swift
//  NetrekServerLibTests
//
//  Bombing, planet fire and army beaming must run as often as in classic,
//  which counts them in 0.1 second steps whatever the frame rate (SSS-299):
//  PLFIGHTFUSE 5 (every 0.5 s) for bombing and planet fire, BEAMFUSE 8
//  (every 0.8 s) for beaming. quozl/netrek-server ntserv/daemon.c at
//  43b641f, lines 377-390, with fuse() at line 71.
//
//  Each test counts the calls through what they do, over 10 seconds of
//  ticks from a fresh universe (timerCount 0, so ticks 1 to 200).
//

import XCTest
@testable import NetrekServerLib

final class FuseRateTests: GameTestCase {

    private var transport: MockPlayerTransport!

    override func setUp() {
        super.setUp()
        // With the robot fill off the human is the only player.
        universe.robotController.fillsEmptySlots = false
        transport = MockPlayerTransport()
        universe.addPlayer(transport: transport, remoteAddress: "test")
        human = universe.players.first { $0.status != .free }
        human.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertTrue(human.receivedCpOutfit(team: .federation, ship: .cruiser))
        XCTAssertEqual(human.status, .alive)
        XCTAssertNil(universe.director)
        XCTAssertEqual(universe.timerCount, 0, "the expected counts assume ticks 1 to 200")
        human.speed = 0
        human.helmSpeed = 0
        human.receivedCpShield(up: false)
        transport.sentData.removeAll()
    }

    /// The ticks in 1...200 that are multiples of `ticks`: how many times a
    /// check that runs every `ticks` ticks runs in these 10 seconds.
    private func expectedCalls(every ticks: Int, seconds: Int = 10) -> Int {
        (seconds * Int(universe.updatesPerSecond)) / ticks
    }

    // Empire mode may put the human on another team than the one asked
    // for, so the planets are picked by the team the human got.
    private var friendlyPlanet: Planet {
        universe.planets.first { $0.team == human.team }!
    }

    private var enemyPlanet: Planet {
        universe.planets.first { $0.team != human.team && $0.team != .independent }!
    }

    // MARK: - Bombing (PLFIGHTFUSE, 0.5 s)

    /// bombTick rolls for each call and does nothing half the time, so the
    /// armies bombed can't give an exact count. On a planet with 4 armies or
    /// fewer every call says "Bombing ineffective" and turns bombing off, so
    /// turning it back on before each tick makes each call send that message
    /// once.
    func testBombingRunsEveryHalfSecond() {
        let planet = enemyPlanet
        human.orbit = planet
        human.receivedCpShield(up: true)   // the planet fires back

        for _ in 0..<(10 * Int(universe.updatesPerSecond)) {
            planet.armies = 4    // planet pops could take it over 4
            human.bomb = true
            universe.timerFired()
        }

        XCTAssertEqual(human.status, .alive)
        let ineffective = Data("Bombing ineffective".utf8)
        let calls = transport.sentData.filter { $0.range(of: ineffective) != nil }.count
        XCTAssertEqual(calls, 20, "classic bombs every 0.5 s: 20 times in 10 s")
        XCTAssertEqual(calls, expectedCalls(every: 10))
    }

    // MARK: - Planet fire (PLFIGHTFUSE, 0.5 s)

    /// A hit from an enemy planet puts 2 + armies/10 damage on the ship in
    /// one tick, far more than a tick of repair (1.12 a second in a cruiser)
    /// takes off. So the ticks where the damage goes up are the hits.
    func testPlanetsFireEveryHalfSecond() {
        let planet = enemyPlanet
        human.orbit = nil
        human.positionX = planet.positionX + 1000   // inside planetRange (1500)
        human.positionY = planet.positionY

        var hits = 0
        for _ in 0..<(10 * Int(universe.updatesPerSecond)) {
            let before = human.damage
            universe.timerFired()
            if human.damage > before {
                hits += 1
            }
        }

        XCTAssertEqual(human.status, .alive)
        XCTAssertEqual(hits, 20, "classic planets fire every 0.5 s: 20 times in 10 s")
        XCTAssertEqual(hits, expectedCalls(every: 10))
    }

    // MARK: - Beaming (BEAMFUSE, 0.8 s)

    /// beam() moves one army per call. 0.8 s is 16 ticks, and 200/16 = 12.5,
    /// so a 10 second window holds 12 or 13 calls depending on where it
    /// starts. From tick 1 the calls are on ticks 16, 32, ... 192: 12.
    func testBeamDownMovesOneArmyEvery0_8Seconds() {
        let planet = friendlyPlanet
        human.orbit = planet
        human.armies = 30
        human.transporter = .beamdown

        runSeconds(10)

        XCTAssertEqual(human.status, .alive)
        XCTAssertEqual(30 - human.armies, 12, "classic beams every 0.8 s: ticks 16, 32, ... 192")
        XCTAssertEqual(30 - human.armies, expectedCalls(every: 16))
    }

    func testBeamUpMovesOneArmyEvery0_8Seconds() {
        let planet = friendlyPlanet
        human.newShip(ship: .assault)
        human.status = .alive
        human.orbit = planet
        human.kills = 10            // room for 20 armies
        human.armies = 0
        planet.armies = 100
        human.transporter = .beamup

        runSeconds(10)

        XCTAssertEqual(human.status, .alive)
        XCTAssertEqual(human.maxArmies, 20)
        XCTAssertEqual(human.armies, 12, "classic beams every 0.8 s: ticks 16, 32, ... 192")
    }
}
