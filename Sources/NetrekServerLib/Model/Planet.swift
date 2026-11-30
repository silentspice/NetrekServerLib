//
//  Planet.swift
//  NetrekServer
//
//  Created by Darrell Root on 6/24/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
// 

import Foundation

public enum PlanetFlags: UInt16 {
    case repair = 0x010
    case fuel = 0x020
    case agri = 0x040
}

public class Planet: Thing, Equatable, Codable {
    
    public var needsUpdate = false
    
    public var positionX: Double { didSet { needsUpdate = true } }
    public var positionY: Double { didSet { needsUpdate = true } }
    public var repair = false { didSet { needsUpdate = true } }
    public var fuel = false { didSet { needsUpdate = true } }
    public var agri = false { didSet { needsUpdate = true } }
    public var planetID: Int
    public var name: String { didSet { needsUpdate = true } }
    public var team: Team {
        didSet {
            needsUpdate = true
        }
    }
    /// The team that owns this planet at the start of a classic game.
    /// Settable only inside the library, so a director's game start can put
    /// the classic value back on a planet loaded from a file (SSS-296).
    public private(set) var initialTeam: Team
    public var homeworld: Bool { didSet { needsUpdate = true } }
    public var armies = Int.random(in: 4 ..< 14) { didSet { needsUpdate = true } }
    public var seen: [Team:Bool] = [:] { didSet { needsUpdate = true } }
    
    public var info: UInt8 {
        var returnVal: UInt8 = 0
        for team in Team.allCases {
            if seen[team]! == true {
                returnVal += UInt8(team.rawValue)
            }
        }
        return returnVal
    }
    
    
    public init(planetID: Int, positionX: Double, positionY: Double, name: String, team: Team, homeworld: Bool = false) {
        self.planetID = planetID
        self.positionX = positionX
        self.positionY = positionY
        self.name = name
        self.team = team
        self.initialTeam = team //used in empire mode when planet is indi
        self.homeworld = homeworld
        
        for team in Team.allCases {
            seen[team] = false
        }
        seen[self.team] = true
        
        if homeworld {
            self.fuel = true
            self.repair = true
        }
        if Int.random(in: 0 ..< 2) == 0 { self.fuel = true }
        if Int.random(in: 0 ..< 3) == 0 { self.repair = true }
        if Int.random(in: 0 ..< 4) == 0 {self.agri = true}
    }
    
    /// Puts this planet back as `start` has it: place, name, owner,
    /// homeworld, armies, facilities and which teams have seen it. The
    /// planet stays the same object, so a player's homeworld, orbit or lock
    /// still points at the live planet. `start` must be a fresh planet that
    /// no game is using, as `Universe.makeClassicPlanets()` makes.
    func reset(toStartOf start: Planet) {
        positionX = start.positionX
        positionY = start.positionY
        name = start.name
        team = start.team
        initialTeam = start.initialTeam
        homeworld = start.homeworld
        armies = start.armies
        fuel = start.fuel
        repair = start.repair
        agri = start.agri
        seen = start.seen
    }

    public static func == (lhs: Planet, rhs: Planet) -> Bool {
        if (lhs.name == rhs.name && lhs.positionX == rhs.positionX && lhs.planetID == rhs.planetID) {
            return true
        } else {
            return false
        }
    }

    public func pop() {
        logger.debug("POP-Before planet \(self.name) armies \(armies)")
        // dont pop if no humans playing
        guard let _ = universe.players.first(where: {$0.human && $0.status != .free}) else {
            return
        }
        
        //dont pop indi planets
        switch self.armies {
        case 0:
            return
        case 1 ..< 5:
            if Int.random(in: 0 ..< 20) == 0 {
                self.armies += 1
            }
            if Int.random(in: 0 ..< 10) == 0 {
                self.armies += Int.random(in: 1 ..< 3)
            }
            if self.agri {
                self.armies += 1
            }
        case 5 ..< 30:
            if Int.random(in: 0 ..< 10) == 0 {
                self.armies += Int.random(in: 1 ..< 3)
            }
            if self.agri && Int.random(in: 0 ..< 5) == 0 {
                self.armies += 1
            }
        default:
            return
        }
    }
    public func beamDownArmy(player: Player) {
        // player army already subtracted by calling function
        guard player.team != self.team else {
            self.armies += 1
            player.universe.director?.armyDelivered(by: player, to: self)
            player.sendMessage(message: "Planet \(self.armies) armies.  Ship \(player.armies) armies.")
            return
        }
        switch self.armies {
        case 0:
            // planet captured
            self.team = player.team
            self.armies += 1
            player.kills += 0.25
            for recipient in universe.players.filter ({ $0.status != .free }) {
                recipient.sendMessage(message: "Planet \(self.name) captured by \(player.team.letter)\(player.slot) \(player.user?.name ?? player.team.description)")
            }
            guard let user = player.user else {
                logger.error("\(#file) \(#function) unable to identify user for player \(player.slot)")
                return
            }
            //statistics only after this point
            switch universe.gameState {
            case .intramural:
                user.intramuralArmies += 1
                user.intramuralPlanets += 1
            case .tmode:
                user.tArmies += 1
                user.tPlanets += 1
            }
            if serverConfiguration.gameStyle == .empire {
                universe.checkForWin()
            }
        case 1: //armies, will make indi
            self.team = .independent
            self.armies = 0
            player.kills += 0.02
            for recipient in universe.players.filter ({ $0.status != .free }) {
                recipient.sendMessage(message: "Planet \(self.name) destroyed by \(player.team.letter)\(player.slot) \(player.user?.name ?? player.team.description)")
            }
            //statistics only
            guard let user = player.user else {
                logger.error("\(#file) \(#function) unable to identify user for player \(player.slot)")
                return
            }
            switch universe.gameState {
            case .intramural:
                user.intramuralArmies += 1
            case .tmode:
                user.tArmies += 1
            }
            if serverConfiguration.gameStyle == .bronco {
                universe.checkForWin()
            }
            return
        case 2...:
            self.armies -= 1
            player.kills += 0.02
            player.sendMessage(message: "Planet \(self.armies) armies.  Ship \(player.armies) armies.")
            //statistics only
            guard let user = player.user else {
                logger.error("\(#file) \(#function) unable to identify user for player \(player.slot)")
                return
            }
            switch universe.gameState {
            case .intramural:
                user.intramuralArmies += 1
            case .tmode:
                user.tArmies += 1
            }
            return
        default: // should not get here
            logger.error("\(#file) \(#function) unexpected planetary armies \(self.armies)")
            return
        }
    }
}
