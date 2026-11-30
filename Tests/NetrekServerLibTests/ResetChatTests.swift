import XCTest
@testable import NetrekServerLib

/// SSS-256: a debug shortcut from the original server let any player reset
/// the whole galaxy by chatting "reset34223". That text is now ordinary chat.
final class ResetChatTests: XCTestCase {

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        universe = Universe()
    }

    private func chatPacket(_ text: String) -> Data {
        var data = Data(count: 84)
        data[0] = 1       // CP_MESSAGE
        data[1] = 8       // MALL
        for (index, byte) in text.utf8.enumerated() { data[4 + index] = byte }
        return data
    }

    func testResetChatText_DoesNotResetTheGalaxy_AndIsRelayedAsChat() {
        let sender = MockPlayerTransport()
        let listener = MockPlayerTransport()
        universe.players[0].connected(transport: sender, remoteAddress: "test:1")
        universe.players[1].connected(transport: listener, remoteAddress: "test:2")
        universe.players[0].status = .alive
        universe.players[1].status = .alive

        universe.planets[1].armies = 77
        universe.planets[11].armies = 66
        let planetsBefore = universe.planets.map { ObjectIdentifier($0) }
        listener.sentData = []

        ClientPacketDispatcher(transport: sender).dispatch(data: chatPacket("reset34223"))

        XCTAssertEqual(universe.planets[1].armies, 77, "galaxy must not be reset by chat")
        XCTAssertEqual(universe.planets[11].armies, 66)
        XCTAssertEqual(universe.planets.map { ObjectIdentifier($0) }, planetsBefore)

        let chats = listener.sentData.filter { $0.first == 1 } // SP_MESSAGE
        XCTAssertTrue(chats.contains { String(decoding: $0, as: UTF8.self).contains("reset34223") },
                      "text should be delivered like any other chat message")
    }
}
