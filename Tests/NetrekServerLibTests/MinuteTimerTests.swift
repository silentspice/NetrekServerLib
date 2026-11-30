//
//  MinuteTimerTests.swift
//  NetrekServerLibTests
//
//  The "once per minute" block in Universe.timerFired must run once a
//  minute, not every 60 ticks (SSS-298).
//

import XCTest
@testable import NetrekServerLib
import NetrekWire

final class MinuteTimerTests: GameTestCase {

    /// SP_STATS is sent only by Player.minuteTimerFired, one packet per
    /// call, to every player. So the SP_STATS packets about the human that
    /// reach the human's own transport count the human's minuteTimerFired
    /// calls, with no test hook in the engine.
    func testMinuteTimerFiresOncePerMinute() {
        // With the robot fill off the human stays the only player.
        universe.robotController.fillsEmptySlots = false
        let transport = MockPlayerTransport()
        universe.addPlayer(transport: transport, remoteAddress: "test")
        human = universe.players.first { $0.status != .free }
        human.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertTrue(human.receivedCpOutfit(team: .federation, ship: .cruiser))
        XCTAssertNotNil(human.user, "SP_STATS needs the player's user")
        XCTAssertNil(universe.director)

        let statsSize = SP_STATS().size
        let statsType = SP_STATS().type
        let slot = UInt8(human.slot)
        transport.sentData.removeAll()

        runSeconds(120)

        XCTAssertEqual(universe.players.filter { $0.status != .free }.count, 1,
                       "the test expects the human to be the only player")
        let statsAboutHuman = transport.sentData.filter {
            $0.count == statsSize && $0[0] == statsType && $0[1] == slot
        }
        XCTAssertEqual(statsAboutHuman.count, 2,
                       "120 seconds of ticks should run the minute timer twice")
    }
}
