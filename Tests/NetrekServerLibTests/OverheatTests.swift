//
//  OverheatTests.swift
//  NetrekServerLibTests
//
//  Weapon and engine heat as classic has it (NetrekServerLib issues 15
//  and 16, SSS-304 and SSS-305). Classic `daemon.c` cools every 0.1 s by
//  the ship's rate. Once heat is over the ship's limit, each 0.1 s has a
//  1 in 40 chance of locking; the lock lasts 100 to 249 tenths of a second
//  (10.0 to 24.9 s) whatever the heat, which keeps cooling. Before, the
//  engine locked at exactly 1000 and unlocked only at 0 (25 s for a
//  starbase, 50 s for a cruiser), and scouts and battleships cooled at 20
//  a second instead of 30.
//

import XCTest
@testable import NetrekServerLib

final class OverheatTests: GameTestCase {

    private var savedRoll: ((Range<Int>) -> Int)!

    override func setUp() {
        super.setUp()
        savedRoll = Player.overheatRoll
    }

    override func tearDown() {
        Player.overheatRoll = savedRoll
        super.tearDown()
    }

    private func fly(_ ship: ShipType) {
        // A director, so a starbase can launch and no robots come.
        startGame(ship: ship, director: FakeDirector())
        human.speed = 0
        human.helmSpeed = 0
    }

    /// Ticks of game time in tenths of a second.
    private func runTenths(_ tenths: Int) {
        for _ in 0..<(tenths * Int(universe.updatesPerSecond) / 10) {
            universe.timerFired()
        }
    }

    // MARK: - Limits

    func testHeatLimits_AreClassics() {
        for ship in [ShipType.scout, .destroyer, .cruiser, .battleship, .assault, .starbase] {
            XCTAssertEqual(ship.maxWeaponTemp, ship == .starbase ? 1300 : 1000, "\(ship) weapons")
            XCTAssertEqual(ship.maxEngineTemp, ship == .assault ? 1200 : 1000, "\(ship) engines")
        }
    }

    // MARK: - Cooling

    func testWeapons_CoolAtTheShipsRate() {
        for ship in [ShipType.scout, .destroyer, .cruiser, .battleship, .assault, .starbase] {
            setUp()
            fly(ship)
            human.wtmp = 900
            runTenths(100)

            XCTAssertEqual(human.wtmp, 900 - ship.weaponCoolRate * 10, "\(ship) sheds \(ship.weaponCoolRate) a second")
            tearDown()
        }
    }

    // MARK: - Weapons

    func testWeapons_DoNotLockAtTheLimit() {
        Player.overheatRoll = { $0.lowerBound }   // every chance comes up
        fly(.cruiser)
        human.wtmp = 1000
        runTenths(1)

        XCTAssertFalse(human.weaponsOverheated, "Classic locks only once heat is over the limit")
    }

    func testStarbase_CanRunHotterThanOtherShips() {
        Player.overheatRoll = { $0.lowerBound }
        fly(.starbase)
        human.wtmp = 1250
        runTenths(10)

        XCTAssertFalse(human.weaponsOverheated)
    }

    func testWeapons_OverTheLimit_MayFireUntilTheLockComes() {
        Player.overheatRoll = { $0.upperBound - 1 }   // the 1 in 40 never comes up
        fly(.cruiser)
        human.wtmp = 1500
        runTenths(10)

        XCTAssertFalse(human.weaponsOverheated)
        human.fireTorpedo(direction: 0)
        XCTAssertGreaterThan(human.wtmp, 1300, "A torpedo still fires, and heats")
    }

    func testWeaponLock_LastsItsTimeThenLiftsWhileHeatKeepsCooling() {
        // The chance comes up at once, and the lock is the shortest: 100 tenths.
        Player.overheatRoll = { $0.lowerBound }
        fly(.cruiser)
        human.wtmp = 1100
        runTenths(1)
        XCTAssertTrue(human.weaponsOverheated)

        // Cooling comes first each 0.1 s, then the lock counts down.
        runTenths(99)
        XCTAssertTrue(human.weaponsOverheated, "Still locked at 9.9 s")
        XCTAssertEqual(human.wtmp, 1100 - 2 * 100, "Heat keeps cooling while locked, 2 each 0.1 s")

        runTenths(1)
        XCTAssertFalse(human.weaponsOverheated, "Lifted after 10 s, though heat is far from 0")
        XCTAssertGreaterThan(human.wtmp, 800)
    }

    func testWeaponLock_LongestIs249Tenths() {
        var calls = 0
        // First roll: the 1 in 40 comes up. Second: the longest lock.
        Player.overheatRoll = { range in calls += 1; return calls == 2 ? range.upperBound - 1 : range.lowerBound }
        fly(.starbase)
        human.wtmp = 1310
        runTenths(1)
        XCTAssertTrue(human.weaponsOverheated)

        runTenths(248)
        XCTAssertTrue(human.weaponsOverheated, "Still locked at 24.9 s")
        runTenths(1)
        XCTAssertFalse(human.weaponsOverheated)
    }

    // MARK: - Engines

    func testEngineLock_StopsTheShipAndLastsItsTime() {
        Player.overheatRoll = { $0.lowerBound }
        fly(.cruiser)
        human.helmSpeed = 6
        human.etmp = 1100
        runTenths(1)

        XCTAssertTrue(human.enginesOverheated)
        XCTAssertEqual(human.helmSpeed, 0, "Classic sets the desired speed to 0")
        runTenths(99)
        XCTAssertTrue(human.enginesOverheated, "Still locked at 9.9 s")
        runTenths(1)
        XCTAssertFalse(human.enginesOverheated, "Lifted after 10 s")
    }

    func testAssault_EnginesRunHotterThanOtherShips() {
        Player.overheatRoll = { $0.lowerBound }
        fly(.assault)
        human.etmp = 1150
        runTenths(1)

        XCTAssertFalse(human.enginesOverheated)
    }
}
