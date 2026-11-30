import XCTest
@testable import NetrekServerLib

final class TransportTests: XCTestCase {

    var testUniverse: Universe!

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        testUniverse = Universe()
    }

    func testMockTransportReceivesSendCalls() {
        let player = testUniverse.players[0]
        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")
        player.newShip(ship: .cruiser)
        player.status = .alive

        // Clear any packets sent during connection setup
        let initialCount = transport.sentData.count
        let testData = Data([0x01, 0x02, 0x03, 0x04])
        player.sendData(testData)

        XCTAssertEqual(transport.sentData.count, initialCount + 1)
        XCTAssertEqual(transport.sentData.last, testData)
    }

    func testFlushCallsTransportFlush() {
        let player = testUniverse.players[0]
        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")

        let initialFlushCount = transport.flushCount
        player.flush()

        XCTAssertEqual(transport.flushCount, initialFlushCount + 1)
    }

    func testDisconnectTriggersReset() {
        let player = testUniverse.players[0]
        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")
        player.newShip(ship: .cruiser)
        player.status = .alive
        player.team = .federation

        player.disconnected()

        XCTAssertNotEqual(player.status, .alive)
    }

    func testSendWithNoTransport() {
        let player = testUniverse.players[0]
        // No transport connected - should not crash
        let testData = Data([0x01, 0x02])
        player.sendData(testData)
        player.flush()
    }

    func testMultipleSends() {
        let player = testUniverse.players[0]
        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")

        let initialCount = transport.sentData.count
        let data1 = Data([0x01])
        let data2 = Data([0x02])
        let data3 = Data([0x03])
        player.sendData(data1)
        player.sendData(data2)
        player.sendData(data3)

        XCTAssertEqual(transport.sentData.count, initialCount + 3)
    }
}
