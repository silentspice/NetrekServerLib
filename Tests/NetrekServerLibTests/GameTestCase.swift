//
//  GameTestCase.swift
//  NetrekServerLibTests
//
//  Drives a real Universe tick by tick. Fuses, timers and the director's
//  once-a-second turn all count game ticks, so stepping the ticks tests
//  them without waiting.
//

import XCTest
@testable import NetrekServerLib

class GameTestCase: XCTestCase {

    var human: Player!

    override func setUp() {
        super.setUp()
        serverConfiguration = ServerConfiguration(gameStyle: .empire,
                                                  directory: NSTemporaryDirectory() + "netrek-tests")
        try? FileManager.default.createDirectory(atPath: serverConfiguration.directory,
                                                 withIntermediateDirectories: true)
        universe.timer?.invalidate()
        universe = Universe()
        universe.timer?.invalidate()   // the test steps the clock itself
    }

    override func tearDown() {
        universe.timer?.invalidate()
        super.tearDown()
    }

    /// Connects a human and flies them in `ship` for `team`, from the
    /// classic galaxy. A director, if given, is set before the human logs
    /// in, the order a mission uses. With a director the robot fill doesn't
    /// run and a starbase may launch with no kills, so a test can fly any
    /// ship alone.
    @discardableResult
    func startGame(ship: ShipType = .cruiser, team: Team = .federation,
                   director: GameDirector? = nil,
                   transport: MockPlayerTransport = MockPlayerTransport()) -> MockPlayerTransport {
        universe.addPlayer(transport: transport, remoteAddress: "test")
        human = universe.players.first { $0.status != .free }
        universe.resetPlanetsToClassicStart()
        universe.director = director
        if let homeworld = universe.homeworld[team] {
            human.homeworld = homeworld   // empire mode outfits by homeworld
        }
        human.receivedCpLogin(name: "tester", password: "", userinfo: "test")
        XCTAssertTrue(human.receivedCpOutfit(team: team, ship: ship))
        return transport
    }

    /// Game ticks only, as fast as they run.
    func runSeconds(_ seconds: Int) {
        for _ in 0..<(seconds * Int(universe.updatesPerSecond)) {
            universe.timerFired()
        }
    }

    /// Game ticks that also let the main queue run, where a death's
    /// "dead" and respawn steps are scheduled one and two seconds later.
    func runRealSeconds(_ seconds: Double) {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            universe.timerFired()
            RunLoop.main.run(until: Date().addingTimeInterval(1 / universe.updatesPerSecond))
        }
    }

    /// The text of every SP_MESSAGE sent to `transport`.
    func messages(_ transport: MockPlayerTransport) -> [String] {
        transport.sentData.filter { $0.first == 1 }.map { data in
            String(decoding: data.dropFirst(4).prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    /// Robots of any kind flying or waiting in a slot.
    var robots: [Player] {
        universe.players.filter { $0.status != .free && $0.robot != nil }
    }

    /// An enemy cruiser in a free slot, `dx`, `dy` from the human.
    func enemy(team: Team = .roman, dx: Double = 6000, dy: Double = 0) -> Player {
        let enemy = universe.players.last { $0.status == .free }!
        enemy.newShip(ship: .cruiser)
        enemy.team = team
        enemy.status = .alive
        enemy.positionX = human.positionX + dx
        enemy.positionY = human.positionY + dy
        return enemy
    }
}

/// A director that records what the server tells it.
final class FakeDirector: GameDirector {
    var isActive = true
    var playerStartPlanet: Int?
    /// The universe's tick count at each once-a-second call.
    private(set) var secondTicks: [Int] = []
    private(set) var destroyed: [(player: Player, attacker: Player?)] = []
    private(set) var delivered: [(player: Player, planetID: Int)] = []
    var onSecond: (() -> Void)?

    func secondTimerFired(universe: Universe) {
        secondTicks.append(universe.timerCount)
        onSecond?()
    }

    func playerDestroyed(_ player: Player, attacker: Player?) {
        destroyed.append((player, attacker))
    }

    func armyDelivered(by player: Player, to planet: Planet) {
        delivered.append((player, planet.planetID))
    }
}

/// A robot that does nothing but say where its ship enters, and log its
/// once-a-second turn.
final class PlacedRobot: Robot {
    let userinfo = "PlacedBot"
    let preferredShip = ShipType.cruiser
    weak var me: Player?
    var entry: Location?
    var onSecond: (() -> Void)?

    init(player: Player, universe: Universe) {
        me = player
    }

    func secondTimerFired() {
        onSecond?()
    }

    func entryPosition(for player: Player) -> Location? {
        entry
    }
}
