//
//  WhyDeadTests.swift
//  NetrekServerLibTests
//
//  Death reasons (SP_YOU whydead) are the classic server's codes, so the
//  client can name the cause of any death. Each game-ending path sends the
//  classic code and kills the same ships at the same moment as before
//  (SSS-224).
//

import XCTest
@testable import NetrekServerLib
import NetrekWire

final class WhyDeadTests: XCTestCase {

    var testUniverse: Universe!

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        testUniverse = Universe()
        testUniverse.timer?.invalidate()
    }

    override func tearDown() {
        testUniverse.timer?.invalidate()
        super.tearDown()
    }

    /// A living ship in slot `slot` on `team`.
    private func ship(_ slot: Int, on team: Team) -> Player {
        let player = testUniverse.players[slot]
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = team
        return player
    }

    // MARK: - The classic codes

    func testRawValues_MatchTheClassicServer() {
        let classic: [(WhyDead, Int)] = [
            (.none, 0), (.quit, 1), (.torpedo, 2), (.laser, 3), (.planet, 4),
            (.explosion, 5), (.daemon, 6), (.winner, 7), (.ghost, 8), (.genocide, 9),
            (.providence, 10), (.plasma, 11), (.tournEnd, 12), (.over, 13),
            (.tournStart, 14), (.badBinary, 15),
        ]
        for (reason, code) in classic {
            XCTAssertEqual(reason.rawValue, code, "\(reason)")
        }
    }

    func testYouPacket_CarriesTheCode() {
        let player = ship(0, on: .federation)
        player.impact(damage: 9999, whyDead: .winner)
        let packet = SP_YOU(player: player)
        XCTAssertEqual(UInt16(bigEndian: packet.whydead), 7)
    }

    // MARK: - Empire: a conquest

    func testEmpireWin_OtherTeamsExplodeAsWinnerDeaths_WinnersFlyOn() {
        let winner = ship(0, on: .federation)
        let loser = ship(1, on: .roman)

        testUniverse.empireWin(winner: .federation)

        XCTAssertEqual(loser.status, .explode)
        XCTAssertEqual(loser.whydead, .winner)
        XCTAssertEqual(winner.status, .alive, "the winners still go with the reset")
        XCTAssertEqual(winner.whydead, .none)
    }

    func testEmpireResetAfterAConquest_EveryShipExplodesAsAWinnerDeath() {
        let winner = ship(0, on: .federation)
        let loser = ship(1, on: .roman)

        testUniverse.empireReset(whyDead: .winner)

        XCTAssertEqual(winner.status, .explode)
        XCTAssertEqual(winner.whydead, .winner)
        XCTAssertEqual(loser.status, .explode)
        XCTAssertEqual(loser.whydead, .winner)
    }

    func testEmpireReset_OnItsOwn_IsANewGamesStart() {
        let player = ship(0, on: .federation)

        testUniverse.empireReset()

        XCTAssertEqual(player.status, .explode)
        XCTAssertEqual(player.whydead, .tournStart)
    }

    // MARK: - Bronco: a team loses its last planet

    func testBroncoLoss_TheLosingTeamIsGenocided_TheOtherFliesOn() {
        let winner = ship(0, on: .federation)
        let loser = ship(1, on: .roman)

        testUniverse.broncoLoss(loser: .roman)

        XCTAssertEqual(loser.status, .explode)
        XCTAssertEqual(loser.whydead, .genocide)
        XCTAssertEqual(winner.status, .alive)
        XCTAssertEqual(winner.whydead, .none)
    }

    func testBroncoReset_IsANewGamesStart() {
        let player = ship(0, on: .federation)

        testUniverse.broncoReset()

        XCTAssertEqual(player.status, .explode)
        XCTAssertEqual(player.whydead, .tournStart)
    }
}
