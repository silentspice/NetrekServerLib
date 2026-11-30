import XCTest
@testable import NetrekServerLib

/// SP_SHIP_CAP: the training server tells a client that asked for SHIP_CAP
/// each class's limits, as a classic server does.
final class ShipCapTests: XCTestCase {

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        universe = Universe()
    }

    private func u16(_ data: Data, _ at: Int) -> Int { Int(data[at]) << 8 | Int(data[at + 1]) }
    private func i32(_ data: Data, _ at: Int) -> Int {
        Int(Int32(bitPattern: UInt32(data[at]) << 24 | UInt32(data[at + 1]) << 16 | UInt32(data[at + 2]) << 8 | UInt32(data[at + 3])))
    }

    func testShipCap_HasTheClassicLayout() {
        let data = MakePacket.spShipCap(ship: .battleship)
        XCTAssertEqual(data.count, 60)
        XCTAssertEqual(data[0], 39)
        XCTAssertEqual(data[1], 0, "0 = add or change a ship")
        XCTAssertEqual(u16(data, 2), ShipType.battleship.rawValue)
        XCTAssertEqual(u16(data, 4), 12, "torpedo speed")
        XCTAssertEqual(u16(data, 6), 120, "phaser damage, which sets the range")
        XCTAssertEqual(i32(data, 8), 8, "max warp")
        XCTAssertEqual(i32(data, 12), 14000, "fuel")
        XCTAssertEqual(i32(data, 16), 130, "shields")
        XCTAssertEqual(i32(data, 20), 130, "hull")
        XCTAssertEqual(i32(data, 24), 1000, "weapon heat limit")
        XCTAssertEqual(i32(data, 28), 1000, "engine heat limit")
        XCTAssertEqual(u16(data, 36), 6, "armies")
        XCTAssertEqual(data[38], UInt8(ascii: "b"))
        let name = String(decoding: data.subdata(in: 40..<56).prefix { $0 != 0 }, as: UTF8.self)
        XCTAssertEqual(name, "BATTLESHIP")
        XCTAssertEqual(data[56], UInt8(ascii: "B"))
        XCTAssertEqual(data[57], UInt8(ascii: "B"))
    }

    func testShipCap_EveryClassMatchesTheEngine() {
        for ship in ShipType.allCases {
            let data = MakePacket.spShipCap(ship: ship)
            XCTAssertEqual(i32(data, 8), Int(ship.maxSpeed), "\(ship)")
            XCTAssertEqual(i32(data, 12), ship.maxFuel, "\(ship)")
            XCTAssertEqual(u16(data, 36), ship.maxArmies, "\(ship)")
            XCTAssertEqual(i32(data, 24), ship.maxWeaponTemp, "\(ship) weapon heat limit")
            XCTAssertEqual(i32(data, 28), ship.maxEngineTemp, "\(ship) engine heat limit")
        }
        XCTAssertEqual(i32(MakePacket.spShipCap(ship: .starbase), 24), 1300)
        XCTAssertEqual(i32(MakePacket.spShipCap(ship: .assault), 28), 1200)
    }

    private func featurePacket(_ name: String) -> Data {
        var data = Data(count: 88)
        data[0] = 60
        data[1] = UInt8(ascii: "C")
        for (index, byte) in name.utf8.enumerated() { data[8 + index] = byte }
        return data
    }

    func testAskingForShipCap_SendsEveryClass() {
        let transport = MockPlayerTransport()
        universe.players[0].connected(transport: transport, remoteAddress: "test:1")
        transport.sentData = []

        ClientPacketDispatcher(transport: transport).dispatch(data: featurePacket("SHIP_CAP"))

        let caps = transport.sentData.filter { $0.first == 39 }
        XCTAssertEqual(caps.map { u16($0, 2) }, ShipType.allCases.map(\.rawValue))
    }

    func testOtherFeatures_SendNoShipCap() {
        let transport = MockPlayerTransport()
        universe.players[0].connected(transport: transport, remoteAddress: "test:1")
        transport.sentData = []

        ClientPacketDispatcher(transport: transport).dispatch(data: featurePacket("TIPS"))

        XCTAssertTrue(transport.sentData.filter { $0.first == 39 }.isEmpty)
    }
}
