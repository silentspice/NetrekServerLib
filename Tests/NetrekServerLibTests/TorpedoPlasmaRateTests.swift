//
//  TorpedoPlasmaRateTests.swift
//  NetrekServerLibTests
//
//  Classic moves torpedoes and plasmas every frame, but does the rest of
//  their work only on 0.1 second boundaries ("do rest of work on torp at
//  normal rate"): a plasma turns toward its target, and a torpedo wobbles,
//  once every 0.1 s (quozl/netrek-server ntserv/daemon.c at 43b641f, lines
//  2173-2175 and 2184-2188). This server ticks every 0.05 s, so these must
//  run every other tick, not every tick (SSS-299).
//

import XCTest
@testable import NetrekServerLib

final class TorpedoPlasmaRateTests: GameTestCase {

    override func setUp() {
        super.setUp()
        // No director and no empire fill: only the ships the test makes.
        universe.robotController.fillsEmptySlots = false
        universe.addPlayer(transport: MockPlayerTransport(), remoteAddress: "test")
        human = universe.players.first { $0.status != .free }
        human.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertTrue(human.receivedCpOutfit(team: .federation, ship: .cruiser))
        human.orbit = nil
        human.speed = 0
        human.helmSpeed = 0
        human.positionX = 50000
        human.positionY = 50000
        human.fuel = human.ship.maxFuel
    }

    /// Runs one second of ticks and counts the ticks on which `direction`
    /// changed.
    private func ticksWhereDirectionChanged(_ direction: () -> Double) -> Int {
        var changes = 0
        for _ in 0..<Int(universe.updatesPerSecond) {
            let before = direction()
            universe.timerFired()
            if direction() != before {
                changes += 1
            }
        }
        return changes
    }

    // MARK: - Plasma tracking

    /// A plasma with a target turns pi/128 (one Netrek direction unit, the
    /// t_turns of every classic ship that has plasma) toward it each time it
    /// tracks. Classic does that 10 times a second.
    func testPlasmaTurnsTowardItsTarget10TimesASecond() {
        human.newShip(ship: .starbase)
        human.orbit = nil
        human.fuel = human.ship.maxFuel
        let enemy = universe.players.last { $0.status == .free }!
        enemy.newShip(ship: .cruiser)
        // Empire mode may put the human on another team than asked for.
        enemy.team = human.team == .roman ? .kazari : .roman
        enemy.status = .alive
        enemy.speed = 0
        enemy.helmSpeed = 0
        // Ahead and well to the north (y grows downward), inside the
        // plasma's 45 degree cone, so the plasma keeps turning left for the
        // whole second.
        enemy.positionX = human.positionX + 6000
        enemy.positionY = human.positionY - 3000

        human.firePlasma(direction: 0)   // east
        XCTAssertTrue(human.plasma.target === enemy)
        let start = human.plasma.direction

        let turns = ticksWhereDirectionChanged { human.plasma.direction }

        XCTAssertEqual(human.plasma.state, .alive)
        XCTAssertEqual(turns, 10, "classic tracks once every 0.1 s")
        XCTAssertEqual(human.plasma.direction - start, 10 * Double.pi / 128, accuracy: 1e-9)
    }

    // MARK: - Torpedo wobble

    /// Torpedo.wobble nudges the direction by a random amount up to pi/90
    /// either way, so each wobble changes it. Classic wobbles torpedoes once
    /// every 0.1 s: 10 times a second.
    func testTorpedoWobbles10TimesASecond() {
        human.lastTorpedoFired = .distantPast   // a new ship is still "reloading"
        human.fireTorpedo(direction: 0)   // east, into empty space
        guard let torpedo = human.torpedoes.first(where: { $0.state == .alive }) else {
            return XCTFail("the torpedo did not fire")
        }

        let wobbles = ticksWhereDirectionChanged { torpedo.direction }

        XCTAssertEqual(torpedo.state, .alive)
        XCTAssertEqual(wobbles, 10, "classic wobbles once every 0.1 s")
    }
}
