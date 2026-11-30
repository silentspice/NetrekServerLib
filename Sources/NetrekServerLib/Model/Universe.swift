//
//  ServerUniverse.swift
//  NetrekServer
//
//  Created by Darrell Root on 5/31/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
//
//  Some rules and values here follow the classic Netrek server
//  (quozl/netrek-server); its copyright notices are in NOTICE.md.
// 

import Foundation

public class Universe {
    
    public let updatesPerSecond = 20.0
    public var timer: Timer?
    //var weakTimer: Timer? = nil
    
    public var timerCount = 0

    /// True on the ticks where something that classic runs every `tenths`
    /// tenths of a second should run. Classic counts these "fuses" in 0.1
    /// second steps whatever the frame rate, and its fuse(X) macro scales
    /// them by the frame rate (quozl/netrek-server ntserv/daemon.c, line 71
    /// and lines 377-380, at 43b641f). At 20 updates a second, 5 tenths is
    /// every 10 ticks.
    func isFuse(tenths: Int) -> Bool {
        return timerCount % max(1, tenths * Int(updatesPerSecond) / 10) == 0
    }
    
    public static let planetFilename = "netrek.planets"
    public let fileManager = FileManager()

    public static let startPlanets = [
        Planet(planetID: 0, positionX: 20000, positionY: 80000, name: "Earth", team: .federation, homeworld: true),
        Planet(planetID: 1, positionX: 10000, positionY: 60000, name: "Rigel", team: .federation, homeworld: false),
        Planet(planetID: 2, positionX: 25000, positionY: 60000, name: "Canopus", team: .federation, homeworld: false),
        Planet(planetID: 3, positionX: 44000, positionY: 81000, name: "Beta Crucis", team: .federation, homeworld: false),
        Planet(planetID: 4, positionX: 39000, positionY: 55000, name: "Organia", team: .federation, homeworld: false),
        Planet(planetID: 5, positionX: 30000, positionY: 90000, name: "Deneb", team: .federation, homeworld: false),
        Planet(planetID: 6, positionX: 45000, positionY: 66000, name: "Ceti Alpha V", team: .federation, homeworld: false),
        Planet(planetID: 7, positionX: 11000, positionY: 75000, name: "Altair", team: .federation, homeworld: false),
        Planet(planetID: 8, positionX: 8000, positionY: 93000, name: "Vega", team: .federation, homeworld: false),
        Planet(planetID: 9, positionX: 32000, positionY: 74000, name: "Alpha Centauri", team: .federation, homeworld: false),
        Planet(planetID: 10, positionX: 20000, positionY: 20000, name: "Rome", team: .roman, homeworld: true),
        Planet(planetID: 11, positionX: 45000, positionY: 7000, name: "Eridani", team: .roman, homeworld: false),
        Planet(planetID: 12, positionX: 4000, positionY: 12000, name: "Aldeberan", team: .roman, homeworld: false),
        Planet(planetID: 13, positionX: 42000, positionY: 44000, name: "Regulus", team: .roman, homeworld: false),
        Planet(planetID: 14, positionX: 13000, positionY: 45000, name: "Capella", team: .roman, homeworld: false),
        Planet(planetID: 15, positionX: 28000, positionY: 8000, name: "Tauri", team: .roman, homeworld: false),
        Planet(planetID: 16, positionX: 28000, positionY: 23000, name: "Draconis", team: .roman, homeworld: false),
        Planet(planetID: 17, positionX: 40000, positionY: 25000, name: "Sirius", team: .roman, homeworld: false),
        Planet(planetID: 18, positionX: 25000, positionY: 44000, name: "Indi", team: .roman, homeworld: false),
        Planet(planetID: 19, positionX: 8000, positionY: 29000, name: "Hydrae", team: .roman, homeworld: false),
        Planet(planetID: 20, positionX: 80000, positionY: 20000, name: "Kazari", team: .kazari, homeworld: true),
        Planet(planetID: 21, positionX: 70000, positionY: 40000, name: "Pliedes V", team: .kazari, homeworld: false),
        Planet(planetID: 22, positionX: 60000, positionY: 10000, name: "Andromeda", team: .kazari, homeworld: false),
        Planet(planetID: 23, positionX: 56400, positionY: 38200, name: "Lalande", team: .kazari, homeworld: false),
        Planet(planetID: 24, positionX: 91120, positionY: 9320, name: "Praxis", team: .kazari, homeworld: false),
        Planet(planetID: 25, positionX: 89960, positionY: 31760, name: "Lyrae", team: .kazari, homeworld: false),
        Planet(planetID: 26, positionX: 70720, positionY: 26320, name: "Scorpii", team: .kazari, homeworld: false),
        Planet(planetID: 27, positionX: 83600, positionY: 45400, name: "Mira", team: .kazari, homeworld: false),
        Planet(planetID: 28, positionX: 54600, positionY: 22600, name: "Cygni", team: .kazari, homeworld: false),
        Planet(planetID: 29, positionX: 73080, positionY: 6640, name: "Achernar", team: .kazari, homeworld: false),
        Planet(planetID: 30, positionX: 80000, positionY: 80000, name: "Orion", team: .orion, homeworld: true),
        Planet(planetID: 31, positionX: 91200, positionY: 56600, name: "Cassiopeia", team: .orion, homeworld: false),
        Planet(planetID: 32, positionX: 70800, positionY: 54200, name: "El Nath", team: .orion, homeworld: false),
        Planet(planetID: 33, positionX: 57400, positionY: 62600, name: "Spica", team: .orion, homeworld: false),
        Planet(planetID: 34, positionX: 72720, positionY: 70880, name: "Procyon", team: .orion, homeworld: false),
        Planet(planetID: 35, positionX: 61400, positionY: 77000, name: "Polaris", team: .orion, homeworld: false),
        Planet(planetID: 36, positionX: 55600, positionY: 89000, name: "Arcturus", team: .orion, homeworld: false),
        Planet(planetID: 37, positionX: 91000, positionY: 94000, name: "Ursae Majoris", team: .orion, homeworld: false),
        Planet(planetID: 38, positionX: 70000, positionY: 93000, name: "Herculis", team: .orion, homeworld: false),
        Planet(planetID: 39, positionX: 86920, positionY: 68920, name: "Antares", team: .orion, homeworld: false),
        
    ]

    public var players: [Player] = []
    
    public var activePlayers: [Player] {
        return self.players.filter({$0.status != .free})
    }
    public var alivePlayers: [Player] {
        return self.players.filter({$0.status == .alive})
    }
    public var humanPlayers: [Player] {
        return self.players.filter({$0.human})
    }
    
    public var planets: [Planet] = [
        Planet(planetID: 0, positionX: 20000, positionY: 80000, name: "Earth", team: .federation, homeworld: true),
        Planet(planetID: 1, positionX: 10000, positionY: 60000, name: "Rigel", team: .federation, homeworld: false),
        Planet(planetID: 2, positionX: 25000, positionY: 60000, name: "Canopus", team: .federation, homeworld: false),
        Planet(planetID: 3, positionX: 44000, positionY: 81000, name: "Beta Crucis", team: .federation, homeworld: false),
        Planet(planetID: 4, positionX: 39000, positionY: 55000, name: "Organia", team: .federation, homeworld: false),
        Planet(planetID: 5, positionX: 30000, positionY: 90000, name: "Deneb", team: .federation, homeworld: false),
        Planet(planetID: 6, positionX: 45000, positionY: 66000, name: "Ceti Alpha V", team: .federation, homeworld: false),
        Planet(planetID: 7, positionX: 11000, positionY: 75000, name: "Altair", team: .federation, homeworld: false),
        Planet(planetID: 8, positionX: 8000, positionY: 93000, name: "Vega", team: .federation, homeworld: false),
        Planet(planetID: 9, positionX: 32000, positionY: 74000, name: "Alpha Centauri", team: .federation, homeworld: false),
        Planet(planetID: 10, positionX: 20000, positionY: 20000, name: "Rome", team: .roman, homeworld: true),
        Planet(planetID: 11, positionX: 45000, positionY: 7000, name: "Eridani", team: .roman, homeworld: false),
        Planet(planetID: 12, positionX: 4000, positionY: 12000, name: "Aldeberan", team: .roman, homeworld: false),
        Planet(planetID: 13, positionX: 42000, positionY: 44000, name: "Regulus", team: .roman, homeworld: false),
        Planet(planetID: 14, positionX: 13000, positionY: 45000, name: "Capella", team: .roman, homeworld: false),
        Planet(planetID: 15, positionX: 28000, positionY: 8000, name: "Tauri", team: .roman, homeworld: false),
        Planet(planetID: 16, positionX: 28000, positionY: 23000, name: "Draconis", team: .roman, homeworld: false),
        Planet(planetID: 17, positionX: 40000, positionY: 25000, name: "Sirius", team: .roman, homeworld: false),
        Planet(planetID: 18, positionX: 25000, positionY: 44000, name: "Indi", team: .roman, homeworld: false),
        Planet(planetID: 19, positionX: 8000, positionY: 29000, name: "Hydrae", team: .roman, homeworld: false),
        Planet(planetID: 20, positionX: 80000, positionY: 20000, name: "Kazari", team: .kazari, homeworld: true),
        Planet(planetID: 21, positionX: 70000, positionY: 40000, name: "Pliedes V", team: .kazari, homeworld: false),
        Planet(planetID: 22, positionX: 60000, positionY: 10000, name: "Andromeda", team: .kazari, homeworld: false),
        Planet(planetID: 23, positionX: 56400, positionY: 38200, name: "Lalande", team: .kazari, homeworld: false),
        Planet(planetID: 24, positionX: 91120, positionY: 9320, name: "Praxis", team: .kazari, homeworld: false),
        Planet(planetID: 25, positionX: 89960, positionY: 31760, name: "Lyrae", team: .kazari, homeworld: false),
        Planet(planetID: 26, positionX: 70720, positionY: 26320, name: "Scorpii", team: .kazari, homeworld: false),
        Planet(planetID: 27, positionX: 83600, positionY: 45400, name: "Mira", team: .kazari, homeworld: false),
        Planet(planetID: 28, positionX: 54600, positionY: 22600, name: "Cygni", team: .kazari, homeworld: false),
        Planet(planetID: 29, positionX: 73080, positionY: 6640, name: "Achernar", team: .kazari, homeworld: false),
        Planet(planetID: 30, positionX: 80000, positionY: 80000, name: "Orion", team: .orion, homeworld: true),
        Planet(planetID: 31, positionX: 91200, positionY: 56600, name: "Cassiopeia", team: .orion, homeworld: false),
        Planet(planetID: 32, positionX: 70800, positionY: 54200, name: "El Nath", team: .orion, homeworld: false),
        Planet(planetID: 33, positionX: 57400, positionY: 62600, name: "Spica", team: .orion, homeworld: false),
        Planet(planetID: 34, positionX: 72720, positionY: 70880, name: "Procyon", team: .orion, homeworld: false),
        Planet(planetID: 35, positionX: 61400, positionY: 77000, name: "Polaris", team: .orion, homeworld: false),
        Planet(planetID: 36, positionX: 55600, positionY: 89000, name: "Arcturus", team: .orion, homeworld: false),
        Planet(planetID: 37, positionX: 91000, positionY: 94000, name: "Ursae Majoris", team: .orion, homeworld: false),
        Planet(planetID: 38, positionX: 70000, positionY: 93000, name: "Herculis", team: .orion, homeworld: false),
        Planet(planetID: 39, positionX: 86920, positionY: 68920, name: "Antares", team: .orion, homeworld: false),
        
    ]
    //var queue: [Player] = []
    public static let MAXPLAYERS = 32
    public var homeworld: [Team:Planet] = [:]
    
    //var team1 = Team.federation
    //var team2 = Team.roman
    
    //var users: [User] = []
    public var userDatabase = UserDatabase()
    
    public var robotController = RobotController()
    /// Runs a game that is not the classic multiplayer game, such as a
    /// training mission; nil for the classic server (SSS-335).
    public var director: GameDirector?

    /// When true, timerFired() returns early so the world stops advancing.
    /// Used by the in-process training server to implement a pause overlay.
    public var paused: Bool = false

    public var gameState: GameState = .intramural
    public let tModeThreshold = 6
        
    /// Called every 3 minutes from game timer — set by executable for metaserver reporting
    public var onMetaserverReport: (() -> Void)?
    /// Called once during init — set by executable for Bonjour/network advertising
    public var onServerReady: (() -> Void)?

    //https://stackoverflow.com/questions/8304702/how-do-i-create-a-nstimer-on-a-background-thread
    /*func scheduleTimerInBackgroundThread(){
        DispatchQueue.global().async(execute: {
            //This method schedules timer to current runloop.
            self.weakTimer = Timer.scheduledTimer(timeInterval: 0.1, target: self, selector: #selector(self.timerFired), userInfo: nil, repeats: true)
            self.weakTimer?.tolerance = 0.03
            //start runloop manually, otherwise timer won't fire
            //add timer before run, otherwise runloop find there's nothing to do and exit directly.
            RunLoop.current.run()
        })
    }*/
    
    public init() {
        //logger.info("Universe.init")
        
        // attempt to load planet database
        
        if serverConfiguration.persistsPlanets {
            var url = URL(fileURLWithPath: serverConfiguration.directory)
            url.appendPathComponent(Universe.planetFilename)
            let decoder = JSONDecoder()
            do {
                let data = try Data(contentsOf: url)
                let planets = try decoder.decode([Planet].self, from: data)
                self.planets = planets
            } catch {
                logger.critical("Unable to read planet database from \(url) error \(error)")
                logger.critical("Using default planet list")
            }
        }

        //planets = Universe.startPlanets
        for slotnum in 0 ..< Universe.MAXPLAYERS {
            let homeworld: Planet?
            let planetShuffle = planets.shuffled()
            let player: Player
            switch serverConfiguration.gameStyle {
                
            case .bronco:
                player = Player(slot: slotnum, universe: self)
            case .empire:
                homeworld = planetShuffle[slotnum]
                player = Player(slot: slotnum, universe: self, homeworld: homeworld)
            }
            self.players.append(player)
        }

        linkHomeworlds()

        //timer = Timer.scheduledTimer(timeInterval: 1.0 / updatesPerSecond, target: self, selector: #selector(timerFired), userInfo: nil, repeats: true)

        //timer = Timer(timeInterval: 1.0 / updatesPerSecond, target: self, selector: #selector(timerFired), userInfo: nil, repeats: true)
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / updatesPerSecond, repeats: true) {_ in
            self.timerFired()
        }
        timer?.tolerance = 0.3 / updatesPerSecond
        logger.info("Timer initialized")
        if let timer = timer {
            RunLoop.current.add(timer, forMode: RunLoop.Mode.common)
        }
        onServerReady?()
        logger.info("scheduling timer")
    }
    
    deinit {
        logger.critical("universe.deinit")
    }
    /*
     SP_PLANET_LOC pnum= 1 x= 10000 y= 60000 name= Rigel
     SP_PLANET_LOC pnum= 2 x= 25000 y= 60000 name= Canopus
     SP_PLANET_LOC pnum= 3 x= 44000 y= 81000 name= Beta Crucis
     SP_PLANET_LOC pnum= 4 x= 39000 y= 55000 name= Organia
     SP_PLANET_LOC pnum= 5 x= 30000 y= 90000 name= Deneb
     SP_PLANET_LOC pnum= 6 x= 45000 y= 66000 name= Ceti Alpha V
     SP_PLANET_LOC pnum= 7 x= 11000 y= 75000 name= Altair
     SP_PLANET_LOC pnum= 8 x= 8000 y= 93000 name= Vega
     SP_PLANET_LOC pnum= 9 x= 32000 y= 74000 name= Alpha Centauri
     SP_PLANET_LOC pnum= 10 x= 20000 y= 20000 name= Romulus
     SP_PLANET_LOC pnum= 11 x= 45000 y= 7000 name= Eridani
     SP_PLANET_LOC pnum= 12 x= 4000 y= 12000 name= Aldeberan
     SP_PLANET_LOC pnum= 13 x= 42000 y= 44000 name= Regulus
     SP_PLANET_LOC pnum= 14 x= 13000 y= 45000 name= Capella
     SP_PLANET_LOC pnum= 15 x= 28000 y= 8000 name= Tauri
     SP_PLANET_LOC pnum= 16 x= 28000 y= 23000 name= Draconis
     SP_PLANET_LOC pnum= 17 x= 40000 y= 25000 name= Sirius
     SP_PLANET_LOC pnum= 18 x= 25000 y= 44000 name= Indi
     SP_PLANET_LOC pnum= 19 x= 8000 y= 29000 name= Hydrae
     SP_PLANET_LOC pnum= 20 x= 80000 y= 80000 name= Klingus
     SP_PLANET_LOC pnum= 21 x= 70000 y= 40000 name= Pliedes V
     SP_PLANET_LOC pnum= 22 x= 60000 y= 10000 name= Andromeda
     SP_PLANET_LOC pnum= 23 x= 56400 y= 38200 name= Lalande
     SP_PLANET_LOC pnum= 24 x= 91120 y= 9320 name= Praxis
     SP_PLANET_LOC pnum= 25 x= 89960 y= 31760 name= Lyrae
     SP_PLANET_LOC pnum= 26 x= 70720 y= 26320 name= Scorpii
     SP_PLANET_LOC pnum= 27 x= 83600 y= 45400 name= Mira
     SP_PLANET_LOC pnum= 28 x= 54600 y= 22600 name= Cygni
     SP_PLANET_LOC pnum= 29 x= 73080 y= 6640 name= Achernar
     SP_PLANET_LOC pnum= 30 x= 80000 y= 80000 name= Orion
     SP_PLANET_LOC pnum= 31 x= 91200 y= 56600 name= Cassiopeia
     SP_PLANET_LOC pnum= 32 x= 70800 y= 54200 name= El Nath
     SP_PLANET_LOC pnum= 33 x= 57400 y= 62600 name= Spica
     SP_PLANET_LOC pnum= 34 x= 72720 y= 70880 name= Procyon
     SP_PLANET_LOC pnum= 35 x= 61400 y= 77000 name= Polaris
     SP_PLANET_LOC pnum= 36 x= 55600 y= 89000 name= Arcturus
     SP_PLANET_LOC pnum= 37 x= 91000 y= 94000 name= Ursae Majoris
     SP_PLANET_LOC pnum= 38 x= 70000 y= 93000 name= Herculis
     SP_PLANET_LOC pnum= 39 x= 86920 y= 68920 name= Antares
     */
    
    private func linkHomeworlds() {
        homeworld[.federation] = planets.first(where: {$0.name == "Earth"})!
        homeworld[.roman] = planets.first(where: {$0.name == "Rome"})!
        homeworld[.kazari] = planets.first(where: {$0.name == "Kazari"})!
        homeworld[.orion] = planets.first(where: {$0.name == "Orion"})!
    }

    /// Writes the galaxy to `netrek.planets`, unless the configuration
    /// says not to keep it (`persistsPlanets`).
    public func savePlanets() {
        guard serverConfiguration.persistsPlanets else { return }
        logger.info("saving planet database")
        let encoder = JSONEncoder()
        let directory = serverConfiguration.directory
        if !fileManager.directoryExists(directory) {
            do {
                try fileManager.createDirectory(atPath: directory, withIntermediateDirectories: false)
            } catch {
                logger.critical("\(#file) \(#function) Unable to create directory \(directory) error \(error)")
                return
                //fatalError("\(#file) \(#function) Unable to create directory \(directory) error \(error)")
            }
        }

        var url = URL(fileURLWithPath: serverConfiguration.directory)
        url.appendPathComponent(Universe.planetFilename)
        if let encoded = try? encoder.encode(planets) {
            do {
                try encoded.write(to: url, options: .atomic)
            } catch {
                logger.critical("Unable to write planet database to \(url)")
                return
            }
        }
        logger.info("Saved planet database to url \(url)")
    }
    public func shutdownWarning() {
        print("sending shutdown warnings")
        logger.info("Sending shutdown warnings")
        for player in self.activePlayers {
            player.sendMessage(message: "Alert: Netrek Server shutting down.  Try again in a few minutes.")
        }
    }
    public func shutdownComplete() {
        print("shutdown complete")
        exit(0)
    }
    public func randomFreeSlot() -> Int? {
        let freeSlots = self.players.filter({$0.status == .free})
        guard let randomFreeSlot = freeSlots.randomElement() else {
            return nil
        }
        return randomFreeSlot.slot
        /*for (slotnum,player) in self.players.enumerated() {
            if player.status == .free {
                return slotnum
            }
        }
        return nil*/
    }
    public func sendPlanetUpdates(_ forceUpdate: Bool = false) {
        // this is called every 0.1 seconds
        // it only sends updates for planets with needsUpdate set
        // but always sends updates if force = true
        for planet in planets.filter({($0.needsUpdate == true) || forceUpdate}) {
            logger.debug("Sending SP_PLANETs for \(planet.name)")
            let data = MakePacket.spPlanet(planet: planet)
            for player in activePlayers {
                player.sendData(data)
                /*if let context = player.context {
                    context.eventLoop.execute {
                        let buffer = context.channel.allocator.buffer(bytes: data)
                        _ = context.channel.write(buffer)
                    }
                }*/
            }
            planet.needsUpdate = false
        }
    }
    public func timerFired() {
        // Only the current universe ticks. An earlier one whose timer is still
        // running would do its once-a-second work on the global `universe`:
        // its robot fill, or its director's robots, would land in the live
        // game as stray robots (SSS-212).
        guard self === universe else {
            logger.warning("Stopping the timer of a universe that is no longer current")
            timer?.invalidate()
            return
        }
        guard !self.paused else { return }
        self.timerCount += 1
        //logger.trace("\(#file) \(#function) count \(self.timerCount)")
        self.sendPlanetUpdates()
        for player in self.players {
            if player.status != .free {
                player.shortTimerFired()
            }
        }
        
        //pop a planet every half second if we have at least one player
        if timerCount % (Int(updatesPerSecond) / 2) == 0 && players.filter({ $0.status != .free}).count > 0 {
            if let planet = planets.randomElement() {
                planet.pop()
            }
        }
        //once per second actions
        if timerCount % Int(self.updatesPerSecond) == 0 {
            for player in self.players {
                if player.status != .free {
                    player.secondTimerFired()
                }
            }
            robotController.secondTimerFired()
            director?.secondTimerFired(universe: self)
        }
        //once per minute actions
        if timerCount % (60 * Int(self.updatesPerSecond)) == 0 {
            for player in self.players {
                if player.status != .free {
                    player.minuteTimerFired()
                }
            }
        }
        //send a packet every tick
        for player in self.humanPlayers {
            player.flush()
        }
        //metaserver update every 3 minutes
        if timerCount % (180 * Int(self.updatesPerSecond)) == 0 {
            onMetaserverReport?()
        }
        //save planets once per minute
        if timerCount % (60 * Int(self.updatesPerSecond)) == 0 {
            logger.info("Attempting to save planets")
            self.savePlanets()
        }
        // stats report once per 30 minutes
        //TODO  change to 30 minutes
        if timerCount % (60 * Int(self.updatesPerSecond)) == 0 {
            userDatabase.updateStats()
            for player in humanPlayers {
                player.statsReport()
            }
            // save user database after stats report
            try? userDatabase.save()
        }
        
    }
    public func checkForWin() {
        switch serverConfiguration.gameStyle {
            
        case .bronco:
            checkForWinBronco()
        case .empire:
            checkForWinEmpire()
        }
    }
    public func checkForWinEmpire() {
        var planetCount: [Team:Int] = [:]
        for team in Team.allCases {
            planetCount[team] = 0
        }
        for planet in self.planets {
            planetCount[planet.team]! += 1
        }
        let goal = self.planets.count * 3 / 4
        for team in Team.empireTeams {
            if planetCount[team]! >= goal {
                empireWin(winner: team)
            }
        }
    }
    public func checkForWinBronco() {
        var planetCount: [Team:Int] = [:]
        for team in Team.allCases {
            planetCount[team] = 0
        }
        for planet in self.planets {
            planetCount[planet.team]! += 1
        }
        for team in Team.broncoTeams {
            if planetCount[team]! < 1 {
                broncoLoss(loser: team)
            }
        }
    }
    public func broncoLoss(loser: Team) {
        let winner = Team.broncoTeams.filter({$0 != loser}).first!
        for player in humanPlayers {
            player.sendMessage(message: "\(winner) dominates the galaxy!")
        }
        for player in activePlayers.filter({$0.team == loser}) {
            player.impact(damage: 9999, whyDead: .genocide)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.broncoReset()
        }
    }
    
    public func empireWin(winner: Team) {
        for player in humanPlayers {
            player.sendMessage(message: "\(winner) dominates the galaxy!")
        }
        // A conquest ends the game for everyone, as in classic conquer.c:
        // the other teams' ships explode now and the winners' with the
        // reset, all with "winner" as the reason.
        for player in activePlayers.filter({$0.team != winner}) {
            player.impact(damage: 9999, whyDead: .winner)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.empireReset(whyDead: .winner)
        }
    }
    
    /// Every ship explodes with `whyDead`: a new game's start unless the
    /// reset ends a conquest.
    public func empireReset(whyDead: WhyDead = .tournStart) {
        self.planets = [
            Planet(planetID: 0, positionX: 20000, positionY: 80000, name: "Earth", team: .federation, homeworld: true),
            Planet(planetID: 1, positionX: 10000, positionY: 60000, name: "Rigel", team: .federation, homeworld: false),
            Planet(planetID: 2, positionX: 25000, positionY: 60000, name: "Canopus", team: .federation, homeworld: false),
            Planet(planetID: 3, positionX: 44000, positionY: 81000, name: "Beta Crucis", team: .federation, homeworld: false),
            Planet(planetID: 4, positionX: 39000, positionY: 55000, name: "Organia", team: .federation, homeworld: false),
            Planet(planetID: 5, positionX: 30000, positionY: 90000, name: "Deneb", team: .federation, homeworld: false),
            Planet(planetID: 6, positionX: 45000, positionY: 66000, name: "Ceti Alpha V", team: .federation, homeworld: false),
            Planet(planetID: 7, positionX: 11000, positionY: 75000, name: "Altair", team: .federation, homeworld: false),
            Planet(planetID: 8, positionX: 8000, positionY: 93000, name: "Vega", team: .federation, homeworld: false),
            Planet(planetID: 9, positionX: 32000, positionY: 74000, name: "Alpha Centauri", team: .federation, homeworld: false),
            Planet(planetID: 10, positionX: 20000, positionY: 20000, name: "Rome", team: .roman, homeworld: true),
            Planet(planetID: 11, positionX: 45000, positionY: 7000, name: "Eridani", team: .roman, homeworld: false),
            Planet(planetID: 12, positionX: 4000, positionY: 12000, name: "Aldeberan", team: .roman, homeworld: false),
            Planet(planetID: 13, positionX: 42000, positionY: 44000, name: "Regulus", team: .roman, homeworld: false),
            Planet(planetID: 14, positionX: 13000, positionY: 45000, name: "Capella", team: .roman, homeworld: false),
            Planet(planetID: 15, positionX: 28000, positionY: 8000, name: "Tauri", team: .roman, homeworld: false),
            Planet(planetID: 16, positionX: 28000, positionY: 23000, name: "Draconis", team: .roman, homeworld: false),
            Planet(planetID: 17, positionX: 40000, positionY: 25000, name: "Sirius", team: .roman, homeworld: false),
            Planet(planetID: 18, positionX: 25000, positionY: 44000, name: "Indi", team: .roman, homeworld: false),
            Planet(planetID: 19, positionX: 8000, positionY: 29000, name: "Hydrae", team: .roman, homeworld: false),
            Planet(planetID: 20, positionX: 80000, positionY: 20000, name: "Kazari", team: .kazari, homeworld: true),
            Planet(planetID: 21, positionX: 70000, positionY: 40000, name: "Pliedes V", team: .kazari, homeworld: false),
            Planet(planetID: 22, positionX: 60000, positionY: 10000, name: "Andromeda", team: .kazari, homeworld: false),
            Planet(planetID: 23, positionX: 56400, positionY: 38200, name: "Lalande", team: .kazari, homeworld: false),
            Planet(planetID: 24, positionX: 91120, positionY: 9320, name: "Praxis", team: .kazari, homeworld: false),
            Planet(planetID: 25, positionX: 89960, positionY: 31760, name: "Lyrae", team: .kazari, homeworld: false),
            Planet(planetID: 26, positionX: 70720, positionY: 26320, name: "Scorpii", team: .kazari, homeworld: false),
            Planet(planetID: 27, positionX: 83600, positionY: 45400, name: "Mira", team: .kazari, homeworld: false),
            Planet(planetID: 28, positionX: 54600, positionY: 22600, name: "Cygni", team: .kazari, homeworld: false),
            Planet(planetID: 29, positionX: 73080, positionY: 6640, name: "Achernar", team: .kazari, homeworld: false),
            Planet(planetID: 30, positionX: 80000, positionY: 80000, name: "Orion", team: .orion, homeworld: true),
            Planet(planetID: 31, positionX: 91200, positionY: 56600, name: "Cassiopeia", team: .orion, homeworld: false),
            Planet(planetID: 32, positionX: 70800, positionY: 54200, name: "El Nath", team: .orion, homeworld: false),
            Planet(planetID: 33, positionX: 57400, positionY: 62600, name: "Spica", team: .orion, homeworld: false),
            Planet(planetID: 34, positionX: 72720, positionY: 70880, name: "Procyon", team: .orion, homeworld: false),
            Planet(planetID: 35, positionX: 61400, positionY: 77000, name: "Polaris", team: .orion, homeworld: false),
            Planet(planetID: 36, positionX: 55600, positionY: 89000, name: "Arcturus", team: .orion, homeworld: false),
            Planet(planetID: 37, positionX: 91000, positionY: 94000, name: "Ursae Majoris", team: .orion, homeworld: false),
            Planet(planetID: 38, positionX: 70000, positionY: 93000, name: "Herculis", team: .orion, homeworld: false),
            Planet(planetID: 39, positionX: 86920, positionY: 68920, name: "Antares", team: .orion, homeworld: false),
            
        ]
        for player in players {
            player.homeworld = player.getRandomHomeworld()
        }
        for player in activePlayers {
            player.impact(damage: 9999, whyDead: whyDead)
        }
        for player in humanPlayers {
            player.sendMessage(message: "A new war spreads across the new galaxy!")
            player.sendInitialTransfer()
        }
    }
    
    public func broncoReset() {
        self.planets = [
            Planet(planetID: 0, positionX: 20000, positionY: 80000, name: "Earth", team: .federation, homeworld: true),
            Planet(planetID: 1, positionX: 10000, positionY: 60000, name: "Rigel", team: .federation, homeworld: false),
            Planet(planetID: 2, positionX: 25000, positionY: 60000, name: "Canopus", team: .federation, homeworld: false),
            Planet(planetID: 3, positionX: 44000, positionY: 81000, name: "Beta Crucis", team: .federation, homeworld: false),
            Planet(planetID: 4, positionX: 39000, positionY: 55000, name: "Organia", team: .federation, homeworld: false),
            Planet(planetID: 5, positionX: 30000, positionY: 90000, name: "Deneb", team: .federation, homeworld: false),
            Planet(planetID: 6, positionX: 45000, positionY: 66000, name: "Ceti Alpha V", team: .federation, homeworld: false),
            Planet(planetID: 7, positionX: 11000, positionY: 75000, name: "Altair", team: .federation, homeworld: false),
            Planet(planetID: 8, positionX: 8000, positionY: 93000, name: "Vega", team: .federation, homeworld: false),
            Planet(planetID: 9, positionX: 32000, positionY: 74000, name: "Alpha Centauri", team: .federation, homeworld: false),
            Planet(planetID: 10, positionX: 20000, positionY: 20000, name: "Rome", team: .roman, homeworld: true),
            Planet(planetID: 11, positionX: 45000, positionY: 7000, name: "Eridani", team: .roman, homeworld: false),
            Planet(planetID: 12, positionX: 4000, positionY: 12000, name: "Aldeberan", team: .roman, homeworld: false),
            Planet(planetID: 13, positionX: 42000, positionY: 44000, name: "Regulus", team: .roman, homeworld: false),
            Planet(planetID: 14, positionX: 13000, positionY: 45000, name: "Capella", team: .roman, homeworld: false),
            Planet(planetID: 15, positionX: 28000, positionY: 8000, name: "Tauri", team: .roman, homeworld: false),
            Planet(planetID: 16, positionX: 28000, positionY: 23000, name: "Draconis", team: .roman, homeworld: false),
            Planet(planetID: 17, positionX: 40000, positionY: 25000, name: "Sirius", team: .roman, homeworld: false),
            Planet(planetID: 18, positionX: 25000, positionY: 44000, name: "Indi", team: .roman, homeworld: false),
            Planet(planetID: 19, positionX: 8000, positionY: 29000, name: "Hydrae", team: .roman, homeworld: false),
            Planet(planetID: 20, positionX: 80000, positionY: 20000, name: "Kazari", team: .kazari, homeworld: true),
            Planet(planetID: 21, positionX: 70000, positionY: 40000, name: "Pliedes V", team: .kazari, homeworld: false),
            Planet(planetID: 22, positionX: 60000, positionY: 10000, name: "Andromeda", team: .kazari, homeworld: false),
            Planet(planetID: 23, positionX: 56400, positionY: 38200, name: "Lalande", team: .kazari, homeworld: false),
            Planet(planetID: 24, positionX: 91120, positionY: 9320, name: "Praxis", team: .kazari, homeworld: false),
            Planet(planetID: 25, positionX: 89960, positionY: 31760, name: "Lyrae", team: .kazari, homeworld: false),
            Planet(planetID: 26, positionX: 70720, positionY: 26320, name: "Scorpii", team: .kazari, homeworld: false),
            Planet(planetID: 27, positionX: 83600, positionY: 45400, name: "Mira", team: .kazari, homeworld: false),
            Planet(planetID: 28, positionX: 54600, positionY: 22600, name: "Cygni", team: .kazari, homeworld: false),
            Planet(planetID: 29, positionX: 73080, positionY: 6640, name: "Achernar", team: .kazari, homeworld: false),
            Planet(planetID: 30, positionX: 80000, positionY: 80000, name: "Orion", team: .orion, homeworld: true),
            Planet(planetID: 31, positionX: 91200, positionY: 56600, name: "Cassiopeia", team: .orion, homeworld: false),
            Planet(planetID: 32, positionX: 70800, positionY: 54200, name: "El Nath", team: .orion, homeworld: false),
            Planet(planetID: 33, positionX: 57400, positionY: 62600, name: "Spica", team: .orion, homeworld: false),
            Planet(planetID: 34, positionX: 72720, positionY: 70880, name: "Procyon", team: .orion, homeworld: false),
            Planet(planetID: 35, positionX: 61400, positionY: 77000, name: "Polaris", team: .orion, homeworld: false),
            Planet(planetID: 36, positionX: 55600, positionY: 89000, name: "Arcturus", team: .orion, homeworld: false),
            Planet(planetID: 37, positionX: 91000, positionY: 94000, name: "Ursae Majoris", team: .orion, homeworld: false),
            Planet(planetID: 38, positionX: 70000, positionY: 93000, name: "Herculis", team: .orion, homeworld: false),
            Planet(planetID: 39, positionX: 86920, positionY: 68920, name: "Antares", team: .orion, homeworld: false),
            
        ]
        for player in activePlayers {
            player.impact(damage: 9999, whyDead: .tournStart)
        }
        for player in humanPlayers {
            player.sendMessage(message: "A new war spreads across the new galaxy!")
        }
    }
    
    public func player(remoteAddress: String?) -> Player? {
        guard let remoteAddress = remoteAddress else { return nil }
        return self.players.first(where: { $0.remoteAddress == remoteAddress })
    }

    public func player(transport: PlayerTransport) -> Player? {
        return self.players.first(where: { $0.transport === transport })
    }

    // MARK: - The classic galaxy

    /// A new set of the classic 40 planets, with the classic random
    /// armies and facilities. They are new objects, never shared with
    /// `startPlanets` or with a game.
    static func makeClassicPlanets() -> [Planet] {
        Universe.startPlanets.map {
            Planet(planetID: $0.planetID, positionX: $0.positionX, positionY: $0.positionY,
                   name: $0.name, team: $0.initialTeam, homeworld: $0.homeworld)
        }
    }

    /// Puts every planet back as a classic game starts, whatever the
    /// planets held before: a loaded file, a game in progress or an earlier
    /// mission (SSS-296). A director calls this to start its game from
    /// the classic galaxy.
    public func resetPlanetsToClassicStart() {
        let classic = Universe.makeClassicPlanets()
        if planets.map(\.planetID) == classic.map(\.planetID) {
            // The usual case. Reset the planets in place, so everything
            // that holds one still points at the live planet.
            for (planet, start) in zip(planets, classic) {
                planet.reset(toStartOf: start)
            }
        } else {
            // A file of another shape. Take the new planets, and point
            // everything that held an old one at the new one.
            planets = classic
            func live(_ planet: Planet?) -> Planet? {
                guard let planet = planet else { return nil }
                return classic.first { $0.planetID == planet.planetID }
            }
            for player in players {
                player.homeworld = live(player.homeworld) ?? classic[3]
                player.orbit = live(player.orbit)
                player.planetLock = live(player.planetLock)
            }
        }
        linkHomeworlds()
    }

    public func addPlayer(transport: PlayerTransport, remoteAddress: String? = nil) {
        if let player = self.players.first(where: { $0.status == .free }) {
            player.connected(transport: transport, remoteAddress: remoteAddress)
        }
        self.setGameMode()
    }
    
    public func setGameMode() {
        if self.humanPlayers.count >= tModeThreshold {
            self.gameState = .tmode
        } else {
            self.gameState = .intramural
        }

    }
    
    /*func send(playerid: Int, data: Data) {
        guard let player = players[safe: playerid] else {
            logger.error("Error \(#file) \(#function) no connection for id \(playerid) ")
            return
        }
        logger.trace("sending \(data.count) bytes to playerid \(playerid)")
        player.connection?.send(data: data)
    }*/
}
