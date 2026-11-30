import XCTest
@testable import NetrekServerLib
@testable import NetrekProtocol

/// Builds every SP_* packet the server sends and checks that the client
/// side, NetrekProtocol, reads it as one whole packet. A client that embeds
/// the server in process relies on this for every packet.
///
/// Both modules define Universe, Player, Laser, MakePacket, PACKET_SIZES and
/// more, so every name from either one is written with its module.
final class NetrekProtocolCrossCheckTests: XCTestCase {

    private final class Delegate: PacketAnalyzerDelegate {
        var gameState: NetrekProtocol.GameState = .gameActive
        var serverFeatures: [String] = []
        var receiveCount = 0
        func newGameState(_ state: NetrekProtocol.GameState) { gameState = state }
        func triggerReceive() { receiveCount += 1 }
        func updateTeamEligibility(mask: UInt8) {}
        func outfitRefused() {}
    }

    override func setUp() {
        super.setUp()
        NetrekServerLib.serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
        NetrekServerLib.universe = NetrekServerLib.Universe()
    }

    /// One of each SP_* packet, built the way the server builds it.
    private func serverPackets() -> [(name: String, data: Data)] {
        let server = NetrekServerLib.universe
        let player = server.players[0]
        player.team = .federation
        player.ship = .cruiser
        player.user = NetrekServerLib.User(name: "tester", password256Hash: "", userinfo: "tester@host")
        let torpedo = NetrekServerLib.Torpedo(universe: server, player: player, number: 3)
        let plasma = NetrekServerLib.Plasma(universe: server, player: player, number: 0)
        let laser = NetrekServerLib.Laser()
        let planet = server.planets[0]

        var packets: [(name: String, data: Data)] = [
            ("SP_MESSAGE", NetrekServerLib.MakePacket.spMessage(message: "hello", from: 255)),
            ("SP_PLAYER_INFO", NetrekServerLib.MakePacket.spPlayerInfo(player: player)),
            ("SP_KILLS", NetrekServerLib.MakePacket.spKills(player: player)),
            ("SP_PLAYER", NetrekServerLib.MakePacket.spPlayer(player: player)),
            ("SP_TORP_INFO", NetrekServerLib.MakePacket.spTorpInfo(torpedo: torpedo)),
            ("SP_TORP", NetrekServerLib.MakePacket.spTorp(torpedo: torpedo)),
            ("SP_LASER", NetrekServerLib.MakePacket.spLaser(laser: laser)),
            ("SP_PLASMA_INFO", NetrekServerLib.MakePacket.spPlasmaInfo(plasma: plasma)),
            ("SP_PLASMA", NetrekServerLib.MakePacket.spPlasma(plasma: plasma)),
            ("SP_MOTD", NetrekServerLib.MakePacket.spMotd(motd: "welcome")),
            ("SP_YOU", NetrekServerLib.MakePacket.spYou(player: player)),
            ("SP_PLANET", NetrekServerLib.MakePacket.spPlanet(planet: planet)),
            ("SP_PICKOK", NetrekServerLib.MakePacket.spPickOk(true)),
            ("SP_LOGIN", NetrekServerLib.MakePacket.spLogin(success: true)),
            ("SP_FLAGS", NetrekServerLib.MakePacket.spFlags(player: player)),
            ("SP_MASK", NetrekServerLib.MakePacket.spMask(universe: server)),
            ("SP_PSTATUS", NetrekServerLib.MakePacket.spPlayerStatus(player: player)),
            ("SP_HOSTILE", NetrekServerLib.MakePacket.spHostile(player: player)),
            ("SP_PL_LOGIN", NetrekServerLib.MakePacket.spPlLogin(player: player)),
            ("SP_PLANET_LOC", NetrekServerLib.MakePacket.spPlanetLoc(planet: planet)),
        ]
        if let stats = NetrekServerLib.MakePacket.spStats(player: player) {
            packets.append(("SP_STATS", stats))
        } else {
            XCTFail("spStats returned nil for a player with a user")
        }
        for ship in NetrekServerLib.ShipType.allCases {
            packets.append(("SP_SHIP_CAP \(ship)", NetrekServerLib.MakePacket.spShipCap(ship: ship)))
        }
        return packets
    }

    func testEveryServerPacketHasTheClientsSize() {
        for (name, data) in serverPackets() {
            guard let type = data.first else {
                XCTFail("\(name) is empty")
                continue
            }
            guard Int(type) < NetrekProtocol.PACKET_SIZES.count else {
                XCTFail("\(name): type \(type) is not in the client's PACKET_SIZES")
                continue
            }
            XCTAssertEqual(data.count, NetrekProtocol.PACKET_SIZES[Int(type)], "\(name) (type \(type))")
        }
    }

    func testEveryServerPacketParsesWholeInTheClient() {
        for (name, data) in serverPackets() {
            let delegate = Delegate()
            let analyzer = PacketAnalyzer(delegate: delegate, universe: NetrekProtocol.Universe(), textFilter: { $0 })
            analyzer.analyze(incomingData: data)
            // A short or unknown packet leaves bytes behind or stops before
            // asking for more; a whole one does neither.
            XCTAssertNil(analyzer.leftOverData, "\(name) left bytes over")
            XCTAssertEqual(delegate.receiveCount, 1, "\(name) did not parse to the end")
        }
    }

    func testAllServerPacketsParseAsOneStream() {
        let packets = serverPackets()
        let stream = packets.reduce(Data()) { $0 + $1.data }
        let delegate = Delegate()
        let analyzer = PacketAnalyzer(delegate: delegate, universe: NetrekProtocol.Universe(), textFilter: { $0 })
        analyzer.analyze(incomingData: stream)
        XCTAssertNil(analyzer.leftOverData)
        XCTAssertEqual(delegate.receiveCount, 1)
    }

    func testClientReadsWhatTheServerSent() {
        let player = NetrekServerLib.universe.players[0]
        player.user = NetrekServerLib.User(name: "tester", password256Hash: "", userinfo: "tester@host")
        let planet = NetrekServerLib.universe.planets[0]
        let client = NetrekProtocol.Universe()
        let analyzer = PacketAnalyzer(delegate: Delegate(), universe: client, textFilter: { $0 })

        analyzer.analyze(incomingData: NetrekServerLib.MakePacket.spPlLogin(player: player)
            + NetrekServerLib.MakePacket.spPlanetLoc(planet: planet))

        // The client sets planet fields on the main queue; let that run first.
        let drained = expectation(description: "main queue drained")
        DispatchQueue.main.async { drained.fulfill() }
        wait(for: [drained], timeout: 5)

        XCTAssertEqual(client.players[0].name, "tester")
        XCTAssertEqual(client.planets[0].name, planet.name)
    }
}
