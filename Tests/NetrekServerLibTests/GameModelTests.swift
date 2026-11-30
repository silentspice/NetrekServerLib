import XCTest
@testable import NetrekServerLib

final class GameModelTests: XCTestCase {

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(
            gameStyle: .empire,
            directory: NSTemporaryDirectory() + "netrek-test-\(UUID().uuidString)"
        )
    }

    // MARK: - Universe Initialization

    func testUniverseCreates32PlayerSlots() {
        let u = Universe()
        XCTAssertEqual(u.players.count, 32)
    }

    func testUniverseCreates40Planets() {
        let u = Universe()
        XCTAssertEqual(u.planets.count, 40)
    }

    func testAllPlayerSlotsFreeOnInit() {
        let u = Universe()
        for player in u.players {
            XCTAssertEqual(player.status, .free)
        }
    }

    func testPlayerSlotsNumberedCorrectly() {
        let u = Universe()
        for (index, player) in u.players.enumerated() {
            XCTAssertEqual(player.slot, index)
        }
    }

    func testHomeworldsAssigned() {
        let u = Universe()
        let teams: [Team] = [.federation, .roman, .kazari, .orion]
        for team in teams {
            XCTAssertNotNil(u.homeworld[team], "Homeworld missing for \(team)")
            XCTAssertEqual(u.homeworld[team]?.team, team)
            XCTAssertTrue(u.homeworld[team]?.homeworld == true)
        }
    }

    func testInitialGameStateIntramural() {
        let u = Universe()
        XCTAssertEqual(u.gameState, .intramural)
    }

    func testRandomFreeSlotReturnsSlot() {
        let u = Universe()
        let slot = u.randomFreeSlot()
        XCTAssertNotNil(slot)
        if let slot = slot {
            XCTAssertTrue(slot >= 0 && slot < 32)
        }
    }

    // MARK: - Player Outfit (Empire mode)

    func testPlayerOutfitEmpireMode() {
        let u = Universe()
        let player = u.players[0]
        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")

        // In empire mode, team is assigned by homeworld, not requested team
        let success = player.receivedCpOutfit(team: .federation, ship: .cruiser)
        XCTAssertTrue(success)
        XCTAssertEqual(player.status, .alive)
        XCTAssertEqual(player.ship, .cruiser)
        // Team assigned by homeworld in empire mode
        XCTAssertNotEqual(player.team, .independent)
    }

    func testPlayerOutfitBroncoMode() {
        serverConfiguration.gameStyle = .bronco
        let u = Universe()
        let player = u.players[0]
        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")

        let success = player.receivedCpOutfit(team: .federation, ship: .cruiser)
        XCTAssertTrue(success)
        XCTAssertEqual(player.status, .alive)
        XCTAssertEqual(player.team, .federation)
        XCTAssertEqual(player.ship, .cruiser)
    }

    // MARK: - Player newShip

    func testPlayerNewShipResetsStats() {
        let u = Universe()
        let player = u.players[0]
        player.newShip(ship: .cruiser)
        XCTAssertEqual(player.ship, .cruiser)
        XCTAssertEqual(player.damage, 0.0)
        XCTAssertEqual(player.shield, ShipType.cruiser.maxShield)
        XCTAssertEqual(player.speed, 0.0)
        XCTAssertEqual(player.armies, 0)
        XCTAssertFalse(player.cloak)
        XCTAssertFalse(player.bomb)
        XCTAssertFalse(player.repair)
        XCTAssertEqual(player.kills, 0.0)
    }

    func testPlayerNewShipDifferentTypes() {
        let u = Universe()
        let player = u.players[0]

        player.newShip(ship: .battleship)
        XCTAssertEqual(player.shield, ShipType.battleship.maxShield)

        player.newShip(ship: .scout)
        XCTAssertEqual(player.shield, ShipType.scout.maxShield)
    }

    // MARK: - Player Reset

    func testPlayerReset() {
        let u = Universe()
        let player = u.players[0]
        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")
        player.newShip(ship: .cruiser)
        player.team = .federation

        player.reset()

        XCTAssertEqual(player.status, .free)
        XCTAssertNil(player.transport)
        XCTAssertNil(player.user)
        XCTAssertNil(player.robot)
        XCTAssertEqual(player.team, .independent)
    }

    // MARK: - Human Flag

    func testPlayerHumanFlag() {
        let u = Universe()
        let player = u.players[0]
        XCTAssertFalse(player.human)

        let transport = MockPlayerTransport()
        player.connected(transport: transport, remoteAddress: "test:1234")
        player.status = .alive
        XCTAssertTrue(player.human)
    }

    // MARK: - Planet Properties

    func testPlanetHomeworldHasFacilities() {
        let planet = Planet(planetID: 0, positionX: 5000, positionY: 5000, name: "Earth", team: .federation, homeworld: true)
        XCTAssertTrue(planet.homeworld)
        XCTAssertTrue(planet.fuel)
        XCTAssertTrue(planet.repair)
        XCTAssertTrue(planet.armies >= 4)
    }

    func testPlanetNonHomeworld() {
        let planet = Planet(planetID: 10, positionX: 5000, positionY: 5000, name: "Test", team: .roman)
        XCTAssertFalse(planet.homeworld)
        XCTAssertEqual(planet.team, .roman)
        XCTAssertEqual(planet.initialTeam, .roman)
    }

    // MARK: - Add Player / Lookup

    func testAddPlayerAssignsSlot() {
        let u = Universe()
        let transport = MockPlayerTransport()
        u.addPlayer(transport: transport, remoteAddress: "test:1234")

        let assigned = u.players.first(where: { $0.transport != nil })
        XCTAssertNotNil(assigned)
    }

    func testPlayerLookupByRemoteAddress() {
        let u = Universe()
        let transport = MockPlayerTransport()
        u.addPlayer(transport: transport, remoteAddress: "test:1234")

        let found = u.player(remoteAddress: "test:1234")
        XCTAssertNotNil(found)
    }
}
