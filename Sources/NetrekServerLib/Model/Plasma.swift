//
//  Plasma.swift
//  NetrekServer
//
//  Created by Darrell Root on 6/30/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
//
//  Some rules and values here follow the classic Netrek server
//  (quozl/netrek-server); its copyright notices are in NOTICE.md.
// 

import Foundation

public class Plasma: Thing {
    public let explosionDistance = 350.0 //triggers plasma explosion
    public let damageDistance = 2000.0 //plasma damage range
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
    public weak var target: Player? = nil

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
            let spPlasmaInfo = MakePacket.spPlasmaInfo(plasma: self)
            for player in self.universe.players.filter( { $0.status != .free }) {
                player.sendData(spPlasmaInfo)
                /*if let context = player.context {
                    context.eventLoop.execute {
                        let buffer = context.channel.allocator.buffer(bytes: spPlasmaInfo)
                        _ = context.channel.write(buffer)
                    }
                }*/
                logger.debug("Sending SPlasmaInfo")
            }
        }
    }
    public var team: Team
    public weak var player: Player?
    public var positionX: Double = 0
    public var positionY: Double = 0
    public var speed: Double = 15
    //var vectorX: Double = 0
    //var vectorY: Double = 0
    
    public var expiration = Date()
    public let universe: Universe
    
    public init(universe: Universe, player: Player, number: Int) {
        self.universe = universe
        self.team = player.team
        self.player = player
        self.number = number // player.slot
    }
    
    public func reset() {
        self.state = .free
        self.positionX = 0
        self.positionY = 0
        self.speed = 15.0
        self.direction = 0.0
        //self.vectorX = 0
        //self.vectorY = 0
    }
    
    /// How far off the line of fire a plasma looks for a target: 45° each
    /// side. A plasma homes only on an enemy roughly where it was fired.
    public static let targetCone = Double.pi / 4

    /// The live enemy in range closest to the line the plasma was fired
    /// along, inside `targetCone`; nil when none is, so the plasma flies
    /// straight. Before SSS-278 it picked the enemy with the smallest
    /// compass bearing from the shooter, whatever the firing direction, so
    /// a plasma fired away from an enemy turned round toward it.
    public func identifyTarget() -> Player? {
        guard let shooter = self.player else {
            return nil
        }
        let plasmaRange = shooter.ship.plasmaFuse * shooter.ship.plasmaSpeed * Globals.WARP1
        var bestTarget: Player? = nil
        var bestOffset = Double.greatestFiniteMagnitude
        for possibleTarget in universe.players {
            guard possibleTarget.status == .alive, possibleTarget.team != shooter.team else {
                continue
            }
            guard NetrekMath.distance(shooter, possibleTarget) <= plasmaRange else {
                continue
            }
            let bearing = NetrekMath.angle(origin: shooter, target: possibleTarget)
            let offset = abs(NetrekMath.angleDiff(self.direction, bearing))
            if offset <= Plasma.targetCone && offset < bestOffset {
                bestTarget = possibleTarget
                bestOffset = offset
            }
        }
        return bestTarget
    }
    
    public func fire(player: Player, direction: Double) {
        self.direction = direction
        self.positionX = player.positionX
        self.positionY = player.positionY
        self.team = player.team
        self.state = .alive
        self.damage = player.ship.plasmaDamage
        
        self.target = identifyTarget()
        
        if let target = self.target {
            var targetString: String
            if let user = target.user {
                targetString = user.name
            } else {
                targetString = target.team.letter + String(target.slot)
            }
            self.player?.sendMessage(message: "Plasma targeted on \(targetString)")
        } else {
            self.player?.sendMessage(message: "Firing plasma. Unable to identify target")
        }
        //let torpRadian = NetrekMath.directionNetrek2Radian(direction)
        
        //let shipRadian = NetrekMath.directionNetrek2Radian(player.directionNetrek)
        var plasmaVectorX = Double(player.ship.plasmaSpeed) * Globals.WARP1 * cos(self.direction) + player.speed * Globals.WARP1 * cos(player.direction)
        var plasmaVectorY = -1 * Double(player.ship.plasmaSpeed) * Globals.WARP1
            * sin(self.direction) + -1 * player.speed * Globals.WARP1 * sin(player.direction)
        
        let plasmaMagnitude = sqrt(plasmaVectorX * plasmaVectorX + plasmaVectorY * plasmaVectorY) / Globals.WARP1
        
        //Max torp speed is warp 20
        if plasmaMagnitude > 20 {
            plasmaVectorX = plasmaVectorX * 20 / plasmaMagnitude
            plasmaVectorY = plasmaVectorY * 20 / plasmaMagnitude
        }
        //self.vectorX = plasmaVectorX
        //self.vectorY = plasmaVectorY
        self.speed = plasmaMagnitude
        expiration = Date(timeIntervalSinceNow: player.ship.plasmaFuse)
    }
    public func updateDirection() {
        guard let target = target else {
            return
        }
        let targetAngle = NetrekMath.angle(origin: self, target: target)
        let angleDiff = NetrekMath.angleDiff(self.direction,targetAngle)
        if angleDiff > 0 {
            self.direction += Double.pi / 128
        }
        if angleDiff < 0 {
            self.direction -= Double.pi / 128
        }
    }
    
    public func updatePosition() {
        // Classic turns a plasma toward its target once every 0.1 s, not
        // every frame (ntserv/daemon.c lines 2173-2175 at 43b641f).
        if universe.isFuse(tenths: 1) {
            self.updateDirection()
        }
        self.positionX += self.speed * Globals.WARP1 * cos(self.direction) / universe.updatesPerSecond
        self.positionY -= self.speed * Globals.WARP1 * sin(self.direction) / universe.updatesPerSecond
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
    public func detMyPlasma() {
        self.state = .free
        let spPlasma = MakePacket.spPlasma(plasma: self)
        for player in universe.players.filter( {$0.status != .free} ) {
            player.sendData(spPlasma)
            /*if let context = player.context {
                context.eventLoop.execute {
                    let buffer = context.channel.allocator.buffer(bytes: spPlasma)
                    _ = context.channel.write(buffer)
                    logger.debug("Sending SpPlasma to player \(player.slot)")
                }
            }*/
            //player.connection?.send(data: spTorp)
        }
    }
    public func explode() {
        self.state = .explode
        self.expiration = Date()
        for player in universe.players {
            //plasma explosions affect friendly players too!
            //guard player.team != self.team && player.status == .alive else {
            guard player.status == .alive else {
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
            player.impact(damage: ratio * Double(damage), attacker: self.player, whyDead: .plasma)
            debugPrint("distance \(sqrt(distanceSquared)) damage \(ratio * Double(damage))")
        }
    }
    public func shortTimerFired() {
        switch self.state {
            
        case .free:
            return
        case .alive:
            logger.trace("Plasma alive")
            if Date() > self.expiration {
                logger.trace("Plasma expired")
                self.state = .free
            }
            self.updatePosition()
            if self.checkForHit() {
                self.explode()
            }
            let spPlasma = MakePacket.spPlasma(plasma: self)
            for player in universe.players.filter( {$0.status != .free} ) {
                logger.debug("Sending SpPlasma to player \(player.slot)")
                player.sendData(spPlasma)
                /*if let context = player.context {
                    context.eventLoop.execute {
                        let buffer = context.channel.allocator.buffer(bytes: spPlasma)
                        _ = context.channel.write(buffer)
                    }
                    logger.debug("Sending SpPlasma to player \(player.slot)")
                }*/

                //player.connection?.send(data: spTorp)
            }
        case .explode:
            if Date() > self.expiration + 1.0 {
                self.state = .free
                let spPlasma = MakePacket.spPlasma(plasma: self)
                for player in universe.players.filter( {$0.status != .free} ) {
                    logger.debug("Sending SpPlasma to player \(player.slot)")
                    player.sendData(spPlasma)
                    /*if let context = player.context {
                        context.eventLoop.execute {
                            let buffer = context.channel.allocator.buffer(bytes: spPlasma)
                            _ = context.channel.write(buffer)
                        }
                    }*/
                }
            }
        }
    }
}
