//
//  PlasmaTargetingTests.swift
//  NetrekServerLibTests
//
//  A plasma homes only on an enemy near the line it was fired along
//  (SSS-278). It used to pick the enemy with the smallest compass bearing
//  from the shooter, whatever the firing direction, so a starbase plasma
//  fired away from an enemy turned round toward it.
//

import XCTest
@testable import NetrekServerLib

final class PlasmaTargetingTests: GameTestCase {

    // Enemies are cruisers placed `dx`, `dy` from the starbase (y grows
    // downward) by `enemy(dx:dy:)`. Keep them within 7,500: a starbase
    // plasma's fuse is random, so its range runs from 7,500 to 13,500.

    override func setUp() {
        super.setUp()
        // A director, so the starbase can launch with no kills.
        startGame(ship: .starbase, director: FakeDirector())
        human.positionX = 50000
        human.positionY = 50000
        human.fuel = human.ship.maxFuel
    }

    /// Radians as the engine counts them: 0 east, pi/2 north, pi west.
    private let east = 0.0, north = Double.pi / 2, west = Double.pi

    func testFiredAwayFromTheOnlyEnemy_FliesStraight() {
        _ = enemy(dx: 6000, dy: 0)   // due east
        human.firePlasma(direction: west)

        XCTAssertNil(human.plasma.target)
        let start = human.plasma.direction
        for _ in 0..<40 { human.plasma.updateDirection() }
        XCTAssertEqual(human.plasma.direction, start, accuracy: 0.0001, "it must not turn back")
    }

    func testFiredAtAnEnemy_TargetsIt() {
        let ahead = enemy(dx: 6000, dy: 0)
        human.firePlasma(direction: east)

        XCTAssertTrue(human.plasma.target === ahead)
    }

    func testOfTwoEnemies_TargetsTheOneNearestTheLineOfFire() {
        // The old rule chose the smallest bearing (east, 0) whatever the aim.
        _ = enemy(dx: 6000, dy: 0)           // east
        let north = enemy(dx: 0, dy: -6000)  // north
        human.firePlasma(direction: self.north)

        XCTAssertTrue(human.plasma.target === north)
    }

    func testAnEnemyJustOutsideTheCone_IsNotTargeted() {
        // 60 degrees off the line of fire.
        _ = enemy(dx: 3000, dy: -3000 * 3.0.squareRoot())
        human.firePlasma(direction: east)

        XCTAssertNil(human.plasma.target)
    }

    func testAcrossZero_AnEnemyJustBelowEast_IsInsideTheCone() {
        // Bearing about 350 degrees, fired at 10 degrees: 20 degrees apart.
        let below = enemy(dx: 6000, dy: 6000 * tan(10 * Double.pi / 180))
        human.firePlasma(direction: 10 * Double.pi / 180)

        XCTAssertTrue(human.plasma.target === below)
    }

    func testADeadEnemy_IsNotTargeted() {
        let ahead = enemy(dx: 6000, dy: 0)
        ahead.status = .explode
        human.firePlasma(direction: east)

        XCTAssertNil(human.plasma.target)
    }
}
