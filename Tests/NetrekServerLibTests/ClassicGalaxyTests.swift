//
//  ClassicGalaxyTests.swift
//  NetrekServerLibTests
//
//  A game can start from the classic galaxy whatever the planets held
//  before (SSS-296): `resetPlanetsToClassicStart()` puts back every owner,
//  army spread and flag, keeps the planet objects, and never hands out the
//  classic list itself. The embedded server can also skip the planet file
//  altogether. (Moved from FreshGalaxyTests when the missions left the
//  core, SSS-335; the mission start is still tested there.)
//
//  Each test runs in its own temporary directory and puts the global
//  configuration and universe back afterwards, so no other test reads a
//  planet file these tests leave behind.
//

import XCTest
@testable import NetrekServerLib

final class ClassicGalaxyTests: XCTestCase {

    private static let indi = 18

    private var savedConfiguration: ServerConfiguration!
    private var savedUniverse: Universe!
    private var directory: String!

    override func setUp() {
        super.setUp()
        savedConfiguration = serverConfiguration
        savedUniverse = universe
        savedUniverse.timer?.invalidate()
        directory = NSTemporaryDirectory() + "netrek-fresh-galaxy-\(UUID().uuidString)"
        try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        configure(persistsPlanets: true)
    }

    override func tearDown() {
        universe.timer?.invalidate()
        try? FileManager.default.removeItem(atPath: directory)
        serverConfiguration = savedConfiguration
        universe = savedUniverse
        super.tearDown()
    }

    // MARK: - Helpers

    private func configure(persistsPlanets: Bool) {
        serverConfiguration = ServerConfiguration(gameStyle: .empire,
                                                  directory: directory,
                                                  persistsPlanets: persistsPlanets)
    }

    private var planetFile: String {
        (directory as NSString).appendingPathComponent(Universe.planetFilename)
    }

    /// A new Universe made current, its clock stepped by the test.
    @discardableResult
    private func newUniverse() -> Universe {
        universe.timer?.invalidate()
        universe = Universe()
        universe.timer?.invalidate()
        return universe
    }

    private func runSeconds(_ seconds: Int) {
        for _ in 0..<(seconds * Int(universe.updatesPerSecond)) {
            universe.timerFired()
        }
    }

    /// Changes everything a game can change, on every planet.
    private func scramble(_ planets: [Planet]) {
        let teams: [Team] = [.federation, .roman, .kazari, .orion, .independent]
        for planet in planets {
            planet.team = teams[(planet.planetID + 1) % teams.count]
            planet.armies = 37
            planet.fuel.toggle()
            planet.repair.toggle()
            planet.agri.toggle()
            planet.homeworld.toggle()
            for team in Team.allCases { planet.seen[team] = true }
        }
    }

    /// Every planet matches the classic list: owners exactly, armies and
    /// flags within the classic spread.
    private func assertClassicGalaxy(_ planets: [Planet], skipping skipped: Set<Int> = [],
                                     file: StaticString = #filePath, line: UInt = #line) {
        let classic = Universe.startPlanets
        XCTAssertEqual(planets.count, classic.count, file: file, line: line)
        for (planet, start) in zip(planets, classic) where !skipped.contains(start.planetID) {
            let what = "planet \(start.planetID) \(start.name)"
            XCTAssertEqual(planet.planetID, start.planetID, what, file: file, line: line)
            XCTAssertEqual(planet.name, start.name, what, file: file, line: line)
            XCTAssertEqual(planet.positionX, start.positionX, what, file: file, line: line)
            XCTAssertEqual(planet.positionY, start.positionY, what, file: file, line: line)
            XCTAssertEqual(planet.team, start.team, what, file: file, line: line)
            XCTAssertEqual(planet.initialTeam, start.team, what, file: file, line: line)
            XCTAssertEqual(planet.homeworld, start.homeworld, what, file: file, line: line)
            XCTAssertTrue((4 ..< 14).contains(planet.armies), "\(what) armies \(planet.armies)",
                          file: file, line: line)
            for team in Team.allCases {
                XCTAssertEqual(planet.seen[team], team == start.team, "\(what) seen by \(team)",
                               file: file, line: line)
            }
            if start.homeworld {
                XCTAssertTrue(planet.fuel, "\(what) fuel", file: file, line: line)
                XCTAssertTrue(planet.repair, "\(what) repair", file: file, line: line)
            }
        }
    }

    // MARK: - The reset covers everything

    func testReset_PutsEveryPlanetBackToTheClassicGalaxy() {
        newUniverse()
        scramble(universe.planets)
        universe.resetPlanetsToClassicStart()
        assertClassicGalaxy(universe.planets)
    }

    /// A planet taken and saved loads as taken; the reset gives it back.
    func testReset_UndoesASavedCapture() {
        newUniverse()
        universe.planets[Self.indi].team = .federation
        universe.savePlanets()
        newUniverse()
        XCTAssertEqual(universe.planets[Self.indi].team, .federation, "the saved capture loads")

        universe.resetPlanetsToClassicStart()

        XCTAssertEqual(universe.planets[Self.indi].team, .roman)
    }

    /// The file also carries `initialTeam`. The reset puts the classic one back.
    func testReset_PutsBackTheClassicInitialTeamFromTheFile() throws {
        newUniverse()
        let data = try JSONEncoder().encode(universe.planets)
        var objects = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        objects[Self.indi]["team"] = Team.federation.rawValue
        objects[Self.indi]["initialTeam"] = Team.federation.rawValue
        try JSONSerialization.data(withJSONObject: objects).write(to: URL(fileURLWithPath: planetFile))

        newUniverse()
        XCTAssertEqual(universe.planets[Self.indi].initialTeam, .federation, "the file's initialTeam loads")

        universe.resetPlanetsToClassicStart()
        XCTAssertEqual(universe.planets[Self.indi].team, .roman)
        XCTAssertEqual(universe.planets[Self.indi].initialTeam, .roman)
    }

    /// A scrambled galaxy saved and loaded is no different.
    func testReset_AScrambledGalaxyLoadedFromTheFile() {
        newUniverse()
        scramble(universe.planets)
        universe.savePlanets()

        newUniverse()
        XCTAssertEqual(universe.planets[Self.indi].armies, 37, "the scrambled galaxy loads")
        universe.resetPlanetsToClassicStart()
        assertClassicGalaxy(universe.planets)
    }

    /// A file with the planets in another order still gives the classic
    /// galaxy, and everything that points at a planet points into it.
    func testReset_AFileInAnotherOrder() throws {
        newUniverse()
        let data = try JSONEncoder().encode(Array(universe.planets.reversed()))
        try data.write(to: URL(fileURLWithPath: planetFile))

        newUniverse()
        XCTAssertEqual(universe.planets.first?.planetID, 39, "the reversed file loads")
        universe.addPlayer(transport: MockPlayerTransport(), remoteAddress: "test")
        let player = try XCTUnwrap(universe.players.first { $0.status != .free })
        player.homeworld = try XCTUnwrap(universe.planets.first { $0.planetID == 0 })

        universe.resetPlanetsToClassicStart()

        assertClassicGalaxy(universe.planets)
        for (team, planet) in universe.homeworld {
            XCTAssertTrue(universe.planets.contains { $0 === planet }, "\(team) homeworld is not live")
            XCTAssertEqual(planet.team, team)
        }
        for player in universe.players {
            XCTAssertTrue(universe.planets.contains { $0 === player.homeworld },
                          "slot \(player.slot) homeworld is not live")
        }
        XCTAssertTrue(player.homeworld === universe.planets[0])
    }

    /// The reset changes the live planets, so anything already holding one
    /// (a player's homeworld, the homeworld table) still sees the game.
    func testReset_KeepsThePlanetInstances() {
        newUniverse()
        let before = universe.planets
        scramble(universe.planets)
        universe.resetPlanetsToClassicStart()
        for (old, new) in zip(before, universe.planets) {
            XCTAssertTrue(old === new, old.name)
        }
        XCTAssertTrue(universe.homeworld[.federation] === universe.planets[0])
        XCTAssertTrue(universe.homeworld[.roman] === universe.planets[10])
    }

    /// The classic list itself is never handed out to a game.
    func testReset_LeavesTheClassicListAlone() {
        newUniverse()
        universe.resetPlanetsToClassicStart()
        for planet in universe.planets {
            XCTAssertFalse(Universe.startPlanets.contains { $0 === planet }, planet.name)
        }
        universe.planets[Self.indi].team = .federation
        XCTAssertEqual(Universe.startPlanets[Self.indi].team, .roman)
    }

    // MARK: - persistsPlanets

    func testPersistsPlanets_IsOnByDefault() {
        XCTAssertTrue(ServerConfiguration().persistsPlanets)
    }

    func testPersistsPlanetsOff_InitIgnoresThePlanetFile() {
        newUniverse()
        universe.planets[Self.indi].team = .federation
        universe.savePlanets()
        XCTAssertTrue(FileManager.default.fileExists(atPath: planetFile))

        configure(persistsPlanets: false)
        newUniverse()
        XCTAssertEqual(universe.planets[Self.indi].team, .roman)
    }

    func testPersistsPlanetsOff_SaveWritesNothing() {
        configure(persistsPlanets: false)
        newUniverse()
        universe.savePlanets()
        XCTAssertFalse(FileManager.default.fileExists(atPath: planetFile))
    }

    /// The once-a-minute save in the game clock writes nothing either.
    func testPersistsPlanetsOff_TheMinuteSaveWritesNothing() {
        configure(persistsPlanets: false)
        newUniverse()
        runSeconds(61)
        XCTAssertFalse(FileManager.default.fileExists(atPath: planetFile))
    }

    /// The standalone server's minute save still happens.
    func testPersistsPlanetsOn_TheMinuteSaveWritesTheFile() {
        newUniverse()
        runSeconds(61)
        XCTAssertTrue(FileManager.default.fileExists(atPath: planetFile))
    }

    func testPersistsPlanetsOff_SaveLeavesAnExistingFileAsItWas() throws {
        newUniverse()
        universe.planets[Self.indi].team = .federation
        universe.savePlanets()
        let before = try Data(contentsOf: URL(fileURLWithPath: planetFile))

        configure(persistsPlanets: false)
        newUniverse()
        universe.planets[3].team = .orion
        universe.savePlanets()

        let after = try Data(contentsOf: URL(fileURLWithPath: planetFile))
        XCTAssertEqual(before, after)
    }

    /// The standalone server keeps its galaxy across restarts.
    func testPersistsPlanetsOn_SaveAndLoadWorkAsBefore() {
        newUniverse()
        universe.planets[Self.indi].team = .federation
        universe.planets[Self.indi].armies = 21
        universe.planets[3].team = .orion
        universe.savePlanets()

        newUniverse()
        XCTAssertEqual(universe.planets[Self.indi].team, .federation)
        XCTAssertEqual(universe.planets[Self.indi].armies, 21)
        XCTAssertEqual(universe.planets[3].team, .orion)
    }
}
