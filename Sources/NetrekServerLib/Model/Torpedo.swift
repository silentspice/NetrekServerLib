//
//  Torpedo.swift
//  NetrekServer
//
//  Created by Darrell Root on 6/30/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
//
//  Some rules and values here follow the classic Netrek server
//  (quozl/netrek-server); its copyright notices are in NOTICE.md.
// 

import Foundation

public enum TorpedoState {
    case free
    case alive
    case explode
}
public class Torpedo: Thing {
    public let explosionDistance = 350.0 //triggers torp explosion
    public let damageDistance = 2000.0 //torp damage range
    public let number: Int
    public var direction: Double = 0 { // radians
        didSet {
            if direction < 0.0 {
                direction += Double.pi * 2
            }
            if direction >= Double.pi * 2 {
                direction -= Double.pi * 2
            }
        }
    }
        
    public var directionNetrek: Int {
        // 0 - 255
        // inclusive, 0 is straight up, 64 straight right
        let value = Int(64.0 - 128.0 * self.direction / Double.pi)
        if value < 0 {
            return value + 256
        } else {
            return value
        }
    }

    public var damage = 30.0
    public var state: TorpedoState = .free {
        didSet {
            let spTorpInfo = MakePacket.spTorpInfo(torpedo: self)
            for player in self.universe.players.filter( { $0.status != .free }) {
                player.sendData(spTorpInfo)
                /*if let context = player.context {
                    context.eventLoop.execute {
                        let buffer = context.channel.allocator.buffer(bytes: spTorpInfo)
                        _ = context.channel.write(buffer)
                    }
                }*/
                //player.connection?.send(data: spTorpInfo)
                logger.debug("Sending SPTorpInfo")
            }
        }
    }
    public var team: Team
    public weak var player: Player?
    public var positionX: Double = 0
    public var positionY: Double = 0
    
    public var speed: Double = 15
    
    public var expiration = Date()
    public let universe: Universe
    
    public init(universe: Universe, player: Player, number: Int) {
        self.universe = universe
        self.team = player.team
        self.player = player
        self.number = number // 8 * player.slot + torp#
    }
    
    public func reset() {
        self.state = .free
        //self.positionX = 0
        //self.positionY = 0
        self.speed = 15
    }
    
    public func fire(player: Player, direction: Double) {
        self.direction = direction
        self.positionX = player.positionX
        self.positionY = player.positionY
        self.team = player.team
        self.state = .alive
        self.damage = player.ship.torpDamage
                
        let torpVectorX = Double(player.ship.torpSpeed) * Globals.WARP1 * cos(self.direction) + player.speed * Globals.WARP1 * cos(player.direction)
        let torpVectorY = -1 * Double(player.ship.torpSpeed) * Globals.WARP1
            * sin(self.direction) + -1 * player.speed * Globals.WARP1 * sin(player.direction)
        
        var torpSpeed = sqrt(torpVectorX * torpVectorX + torpVectorY * torpVectorY) / Globals.WARP1
        
        //Max torp speed is warp 20
        if torpSpeed > 20 {
            torpSpeed = 20
        }
        self.speed = torpSpeed
        
        expiration = Date(timeIntervalSinceNow: player.ship.torpFuse)
        let spTorp = MakePacket.spTorp(torpedo: self)
        //always send torp to all players when fired
        for player in universe.players.filter({$0.status != .free}) {
            player.sendData(spTorp)
        }
    }
    
    public func updatePosition() {
        self.positionX += cos(self.direction) * self.speed * Globals.WARP1 / universe.updatesPerSecond
        self.positionY -= sin(self.direction) * self.speed * Globals.WARP1 / universe.updatesPerSecond
        if self.state == .alive {
            if self.positionX <= 0 || self.positionX >= Globals.GalaxyWidth || self.positionY <= 0 || self.positionY >= Globals.GalaxyWidth {
                self.explode()
            }
        }
    }
    public func checkForHit() -> Bool {
        for player in universe.players {
            guard player.team != self.team && player.status == .alive else {
                continue
            }
            //efficient check to see if we are close
            guard abs(player.positionX - self.positionX) < explosionDistance && abs(player.positionY - self.positionY) < explosionDistance else {
                continue
            }
            if (player.positionX - self.positionX) * (player.positionX - self.positionX) + (player.positionY - self.positionY) * (player.positionY - self.positionY) < explosionDistance * explosionDistance {
                return true
            }
        }
        return false
    }
    public func detMyTorp() {
        self.state = .free
        let spTorp = MakePacket.spTorp(torpedo: self)
        for player in universe.players.filter( {$0.status != .free} ) {
            player.sendData(spTorp)
            /*if let context = player.context {
                context.eventLoop.execute {
                    let buffer = context.channel.allocator.buffer(bytes: spTorp)
                    _ = context.channel.write(buffer)
                    logger.debug("Sending SpTorp to player \(player.slot)")
                }
            }*/
            //player.connection?.send(data: spTorp)
        }
    }
    public func explode() {
        self.state = .explode
        self.expiration = Date()
        let spTorp = MakePacket.spTorp(torpedo: self)
        for player in universe.players {
            player.sendData(spTorp)
            guard player.team != self.team && player.status == .alive else {
                continue
            }
            //efficient check to see if we are close
            guard abs(player.positionX - self.positionX) < damageDistance && abs(player.positionY - self.positionY) < damageDistance else {
                continue
            }
            let distanceSquared = (player.positionX - self.positionX) * (player.positionX - self.positionX) + (player.positionY - self.positionY) * (player.positionY - self.positionY)
            guard distanceSquared < damageDistance * damageDistance else {
                continue
            }
            let ratio = Double(1 - (distanceSquared) / Double(damageDistance * damageDistance))
            player.impact(damage: ratio * Double(damage), attacker: self.player, whyDead: .torpedo)
        }
    }
    public func wobble() {
        let wobble = Double.random(in: -(Double.pi / 90) ..< (Double.pi / 90))
        self.direction += wobble
    }
    public func shortTimerFired() {
        switch self.state {
            
        case .free:
            return
        case .alive:
            //logger.trace("Torp alive")
            if Date() > self.expiration {
                logger.trace("Torp expired")
                self.state = .free
            }
            // Classic wobbles a torpedo once every 0.1 s, not every frame
            // (ntserv/daemon.c lines 2184-2188 at 43b641f).
            if universe.isFuse(tenths: 1) {
                self.wobble()
            }
            self.updatePosition()
            if self.checkForHit() {
                self.explode()
            }
            let spTorp = MakePacket.spTorp(torpedo: self)
            for player in universe.players.filter( {$0.status != .free} ) {
                //only send torp to player if within 1/10th of galaxy size
                if abs(player.positionX - self.positionX) < Globals.GalaxyWidth / 10 && abs(player.positionY - self.positionY) < Globals.GalaxyWidth / 10 {
                    logger.debug("Sending SpTorp to player \(player.slot)")
                    player.sendData(spTorp)
                }
                /*if let context = player.context {
                    context.eventLoop.execute {
                        let buffer = context.channel.allocator.buffer(bytes: spTorp)
                        _ = context.channel.write(buffer)
                    }
                }*/
                //player.connection?.send(data: spTorp)
            }
        case .explode:
            if Date() > self.expiration + 1.0 {
                self.state = .free
                let spTorp = MakePacket.spTorp(torpedo: self)
                for player in universe.players.filter( {$0.status != .free} ) {
                    logger.debug("Sending SpTorp to player \(player.slot)")
                    player.sendData(spTorp)
                    /*if let context = player.context {
                        context.eventLoop.execute {
                            let buffer = context.channel.allocator.buffer(bytes: spTorp)
                            _ = context.channel.write(buffer)
                            logger.debug("Sending SpTorp to player \(player.slot)")
                        }
                    }*/

                    //player.connection?.send(data: spTorp)
                }
            }
        }
    }
}
