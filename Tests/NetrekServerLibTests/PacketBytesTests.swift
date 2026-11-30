import XCTest
@testable import NetrekServerLib

/// The bytes MakePacket and the dispatcher handle. The SP_* struct sizes
/// and offsets behind them are pinned in NetrekWire's own tests.
final class PacketBytesTests: XCTestCase {

    // MARK: - Bytes on the wire

    func testSpLoginKeymapIsAllZero() {
        let data = MakePacket.spLogin(success: true)
        XCTAssertEqual(data.count, 104)
        XCTAssertEqual(data[0], 17)
        XCTAssertEqual(data[1], 1)
        XCTAssertEqual(Array(data[8..<104]), [UInt8](repeating: 0, count: 96))
    }

    func testSpLaserNoTargetIsNetworkOrder() {
        let laser = Laser()
        laser.target = nil
        let data = MakePacket.spLaser(laser: laser)
        XCTAssertEqual(data.count, 16)
        XCTAssertEqual(Array(data[12..<16]), [0, 0, 0, 255])
    }

    func testSpLaserTargetIsNetworkOrder() {
        let laser = Laser()
        laser.target = 7
        let data = MakePacket.spLaser(laser: laser)
        XCTAssertEqual(Array(data[12..<16]), [0, 0, 0, 7])
    }

    // MARK: - Client to server

    func testCpScanDoesNotDropTheBuffer() {
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        universe = Universe()
        let transport = MockPlayerTransport()
        universe.players[0].connected(transport: transport, remoteAddress: "test:1")
        transport.sentData = []

        // A CP_SCAN, then a CP_FEATURE asking for SHIP_CAP in the same buffer.
        var feature = Data(count: 88)
        feature[0] = 60
        feature[1] = UInt8(ascii: "C")
        for (index, byte) in "SHIP_CAP".utf8.enumerated() { feature[8 + index] = byte }
        ClientPacketDispatcher(transport: transport).dispatch(data: Data([34, 0, 0, 0]) + feature)

        // The packet after the CP_SCAN was still read.
        XCTAssertEqual(transport.sentData.filter { $0.first == 39 }.count, ShipType.allCases.count)
    }
}
