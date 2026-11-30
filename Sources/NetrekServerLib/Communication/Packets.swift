//
//  Packets.swift
//  NetrekServer
//
//  Created by Darrell Root on 6/19/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
// 
//  The SP_* structs themselves live in NetrekWire. These are the
//  initialisers that build them from the engine's own types.
//

import Foundation
import NetrekWire

// SP_TORP_INFO 5 {
extension SP_TORP_INFO {
    public init(team: Team, status: TorpedoState, number: Int) {
        let war: UInt8
        switch team {
            
        case .independent:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.kazari.rawValue + Team.orion.rawValue)
        case .federation:
            war = UInt8(Team.roman.rawValue + Team.kazari.rawValue + Team.orion.rawValue)

        case .roman:
            war = UInt8(Team.federation.rawValue + Team.kazari.rawValue + Team.orion.rawValue)

        case .kazari:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.orion.rawValue)

        case .orion:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.kazari.rawValue )

        case .ogg:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.kazari.rawValue + Team.orion.rawValue)
        }
        let statusByte: UInt8
        switch status {
            
        case .free:
            statusByte = 0
        case .alive:
            statusByte = 1
        case .explode:
            statusByte = 2
        }
        self.init()
        self.war = war
        self.status = statusByte
        self.torpedoNumber = UInt16(number).byteSwapped
    }
}
// SP_TORP 6
extension SP_TORP {
    public init(direction: UInt8, torpedoNum: Int, positionX: Int, positionY: Int) {
        let x: UInt32
        let y: UInt32
        if positionX >= 0 {
            x = UInt32(positionX).byteSwapped
        } else {
            x = 0
        }
        if positionY >= 0 {
            y = UInt32(positionY).byteSwapped
        } else {
            y = 0
        }
        self.init()
        self.direction = direction
        self.torpedoNum = UInt16(torpedoNum).byteSwapped
        self.positionX = x
        self.positionY = y
    }
}

// SP_PHASER 7
extension SP_LASER {
    public init(laser: Laser) {
        let x: UInt32
        let y: UInt32
        let target: UInt32
        if laser.targetPositionX < 0 {
            x = 0
        } else {
            x = UInt32(laser.targetPositionX).byteSwapped
        }
        if laser.targetPositionY < 0 {
            y = 0
        } else {
            y = UInt32(laser.targetPositionY).byteSwapped
        }
        if let laserTarget = laser.target {
            target = UInt32(laserTarget).byteSwapped
        } else {
            target = UInt32(255).byteSwapped
        }
        self.init()
        self.laserID = UInt8(laser.laserID)
        self.status = laser.status.rawValue
        self.direction = NetrekMath.directionRadian2Netrek(laser.direction)
        self.positionX = x
        self.positionY = y
        self.target = target
    }
}

//most of this is SP_TORP_INFO copied
// SP_PLASMA_INFO 8 {
extension SP_PLASMA_INFO {
    public init(team: Team, status: TorpedoState, number: Int) {
        let war: UInt8
        switch team {
            
        case .independent:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.kazari.rawValue + Team.orion.rawValue)
        case .federation:
            war = UInt8(Team.roman.rawValue + Team.kazari.rawValue + Team.orion.rawValue)

        case .roman:
            war = UInt8(Team.federation.rawValue + Team.kazari.rawValue + Team.orion.rawValue)

        case .kazari:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.orion.rawValue)

        case .orion:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.kazari.rawValue )

        case .ogg:
            war = UInt8(Team.federation.rawValue + Team.roman.rawValue + Team.kazari.rawValue + Team.orion.rawValue)
        }
        let statusByte: UInt8
        switch status {
            
        case .free:
            statusByte = 0
        case .alive:
            statusByte = 1
        case .explode:
            statusByte = 2
        }
        self.init()
        self.war = war
        self.status = statusByte
        self.plasmaNumber = UInt16(number).byteSwapped
    }
}
// SP_PLASMA 9
extension SP_PLASMA {
    public init(direction: UInt8, plasmaNum: Int, positionX: Int, positionY: Int) {
        let x: UInt32
        let y: UInt32
        if positionX >= 0 {
            x = UInt32(positionX).byteSwapped
        } else {
            x = 0
        }
        if positionY >= 0 {
            y = UInt32(positionY).byteSwapped
        } else {
            y = 0
        }
        self.init()
        self.direction = direction
        self.plasmaNum = UInt16(plasmaNum).byteSwapped
        self.positionX = x
        self.positionY = y
    }
}

//SP_YOU 12
extension SP_YOU {
    public init(player: Player) {
        let hostile: UInt8
        let war: UInt8
        switch player.team {
            
        case .independent:
            //shoult not get here
            hostile = 1 + 2 + 4 + 8
            war = 1 + 2 + 4 + 8
        case .federation:
            hostile = 2 + 4 + 8
            war = 2 + 4 + 8
        case .roman:
            hostile = 1 + 4 + 8
            war = 1 + 4 + 8
        case .kazari:
            hostile = 1 + 2 + 8
            war = 1 + 2 + 8
        case .orion:
            hostile = 1 + 2 + 4
            war = 1 + 2 + 4
        case .ogg:
            //should not get here
            hostile = 1 + 2 + 4 + 8
            war = 1 + 2 + 4 + 8
        }
        
        //legacy netrek server code adds 0x40 to the tractor number
        let tractor: UInt8
        if let tractorPlayer = player.tractor {
            tractor = UInt8(tractorPlayer.slot + 0x40)
        } else {
            tractor = 0
        }
        //self.tractor = UInt8(player.tractor?.slot + 64 ?? 0)
        let damage: UInt32
        if player.damage >= 0 {
            damage = UInt32(player.damage).byteSwapped
        } else {
            damage = 0
        }
        let shield: UInt32
        if player.shield >= 0 {
            shield = UInt32(player.shield).byteSwapped
        } else {
            shield = 0
        }
        let etmp: UInt16
        if player.etmp >= 0 {
            etmp = UInt16(player.etmp).byteSwapped
        } else {
            etmp = 0
        }
        let wtmp: UInt16
        if player.wtmp >= 0 {
            wtmp = UInt16(player.wtmp).byteSwapped
        } else {
            wtmp = 0
        }
        let fuel: UInt32
        if player.fuel >= 0 {
            fuel = UInt32(player.fuel).byteSwapped
        } else {
            fuel = 0
        }
        
        self.init()
        self.playerNum = UInt8(player.slot)
        self.hostile = hostile
        self.war = war
        self.armies = UInt8(player.armies)
        self.tractor = tractor
        self.flags = player.flags.byteSwapped
        self.damage = damage
        self.shield = shield
        self.fuel = fuel
        self.etmp = etmp
        self.wtmp = wtmp
        self.whydead = UInt16(player.whydead.rawValue).byteSwapped
        self.whodead = UInt16(player.whodead).byteSwapped
    }
}

//SP_PLANET 15
extension SP_PLANET {
    public init(planet: Planet) {
        let armies: UInt32
        if planet.armies >= 0 {
            armies = UInt32(planet.armies).byteSwapped
        } else {
            armies = 0
        }
        var flags: UInt16 = 0
        
        if planet.agri  {
            flags += PlanetFlags.agri.rawValue
        }
        if planet.fuel {
            flags += PlanetFlags.fuel.rawValue
        }
        if planet.repair {
            flags += PlanetFlags.repair.rawValue
        }
        self.init()
        self.planetNum = UInt8(planet.planetID)
        self.owner = UInt8(planet.team.rawValue)
        self.info = planet.info
        self.flags = flags.byteSwapped
        self.armies = armies
    }
}

//SP_PICKOK 16
extension SP_PICKOK {
    public init(_ ok: Bool) {
        self.init()
        self.state = ok ? 1 : 0
    }
}
//SP_LOGIN 17
extension SP_LOGIN {
    public init(success: Bool) {
        self.init()
        self.accept = success ? 1 : 0
    }
}
//SP_FLAGS 18
extension SP_FLAGS {
    public init(player: Player) {
        /*var flags: UInt32 = 0
        if player.shieldsUp {
            flags += PlayerStatus.shield.rawValue
        }
        if player.cloak {
            flags += PlayerStatus.cloak.rawValue
        }*/
        let tractor: UInt8
        if let tractorPlayer = player.tractor {
            tractor = UInt8(tractorPlayer.slot + 0x40)
        } else {
            tractor = 0
        }
        //self.tractor = UInt8(player.tractor?.slot ?? 0)
        self.init()
        self.playerID = UInt8(player.slot)
        self.tractor = tractor
        self.flags = player.flags.byteSwapped
    }
}

//SP_STATS 23
extension SP_STATS {
    public init?(player: Player) {
        guard let user = player.user else {
            return nil
        }
        self.init()
        self.playerID = UInt8(player.slot)
        self.tournamentKills = UInt32(user.tKills).byteSwapped
        self.tournamentLosses = UInt32(user.tLosses).byteSwapped
        self.overallKills = UInt32(user.overallKills).byteSwapped
        self.overallLosses = UInt32(user.overallLosses).byteSwapped
        self.tournamentTicks = UInt32(user.tournamentTicks).byteSwapped
        self.tournamentPlanets = UInt32(user.tPlanets).byteSwapped
        self.tournamentArmies = UInt32(user.tArmies).byteSwapped
        self.starbaseKills = UInt32(user.sbKills).byteSwapped
        self.starbaseLosses = UInt32(user.sbLosses).byteSwapped
        self.intramuralArmies = UInt32(user.intramuralArmies).byteSwapped
        self.intramuralPlanets = UInt32(user.intramuralPlanets).byteSwapped
        self.maxKills100 = UInt32(user.maxKills * 100).byteSwapped
        self.starbaseMaxKills100 = UInt32(user.sbMaxKills * 100).byteSwapped
    }
}

// SP_SHIP_CAP 39
extension SP_SHIP_CAP {
    public init(ship: ShipType) {
        let designation = Array(ship.description.utf8)
        self.init()
        self.shipType = UInt16(ship.rawValue).byteSwapped
        self.torpSpeed = UInt16(ship.torpSpeed).byteSwapped
        // The classic server puts the phaser damage here; range is
        // PHASEDIST (6000) scaled by it.
        self.phaserRange = UInt16(Int(ship.laserDamage)).byteSwapped
        self.maxSpeed = Int32(Int(ship.maxSpeed)).byteSwapped
        self.maxFuel = Int32(ship.maxFuel).byteSwapped
        self.maxShield = Int32(Int(ship.maxShield)).byteSwapped
        self.maxDamage = Int32(Int(ship.maxDamage)).byteSwapped
        self.maxWeaponTemp = Int32(ship.maxWeaponTemp).byteSwapped
        self.maxEngineTemp = Int32(ship.maxEngineTemp).byteSwapped
        self.width = UInt16(20).byteSwapped
        self.height = UInt16(20).byteSwapped
        self.maxArmies = UInt16(ship.maxArmies).byteSwapped
        self.letter = designation[0] | 0x20 // lower case, as the classic server sends
        self.designation1 = designation[0]
        self.designation2 = designation[1]
        self.bitmap = UInt16(ship.rawValue).byteSwapped
    }
}
