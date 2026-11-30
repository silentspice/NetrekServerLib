//
//  ClientPacketDispatcher.swift
//  NetrekServerLib
//
//  NIO-free client packet parser/dispatcher.
//  Extracts the parsing logic from netrek-server's NetrekServerDecoder
//  so it can be used in-process without NIO dependency.
//

import Foundation
import NetrekWire

public class ClientPacketDispatcher {
    private let transport: PlayerTransport
    private var leftOverData: Data?

    let msg_len = 80
    let name_len = 16
    let keymap_len = 96
    let reserved_size = 16
    let key_size = 32

    public init(transport: PlayerTransport) {
        self.transport = transport
    }

    /// Feed raw client data. Parses complete packets and dispatches to Player methods.
    public func dispatch(data: Data) {
        var buffer: Data
        if let leftOver = leftOverData {
            buffer = leftOver + data
            leftOverData = nil
        } else {
            buffer = data
        }

        while !buffer.isEmpty {
            guard let packetType = buffer.first else { return }
            guard let packetLength = CLIENT_PACKET_SIZES[Int(packetType)], packetLength > 0 else {
                logger.error("ClientPacketDispatcher: invalid packet type \(packetType)")
                buffer = Data() // drop remaining data on invalid packet
                return
            }
            guard buffer.count >= packetLength else {
                leftOverData = buffer
                return
            }
            let packetData = Data(buffer.prefix(packetLength))
            buffer = Data(buffer.dropFirst(packetLength))
            dispatchPacket(type: packetType, data: packetData)
        }
    }

    private func getMessage(data: Data) -> String? {
        guard let stringWithNulls = String(data: data, encoding: .ascii) else {
            return nil
        }
        var result = ""
        for char in stringWithNulls {
            if char == "\0" { break }
            result.append(char)
        }
        return result
    }

    private func dispatchPacket(type: UInt8, data: Data) {
        switch type {

        case 1: // CP_MESSAGE
            let group = Int(data[1])
            let indiv = Int(data[2])
            let messageData = Data(data[4 ..< 4 + msg_len])
            var messageString = "message_decode_error"
            if let decoded = getMessage(data: messageData) {
                messageString = decoded
            } else {
                logger.error("ClientPacketDispatcher: unable to decode CP_MESSAGE")
                return
            }

            guard let sender = universe.player(transport: transport) else {
                logger.error("ClientPacketDispatcher: no player for transport (CP_MESSAGE)")
                return
            }
            sender.receivedNetwork()

            logger.debug("CP_MESSAGE from \(sender.slot) group \(group) indiv \(indiv): \(messageString)")

            switch (group & 0x1f) {
            case 8: // MALL
                let prefix = "\(sender.team.letter)\(sender.slot)->ALL: "
                let spMessage = MakePacket.spMessage(message: prefix + messageString, from: UInt8(sender.slot))
                for player in universe.players.filter({ $0.status != .free }) {
                    player.sendData(spMessage)
                }
            case 4: // MTEAM
                guard let destTeam = Team.allCases.filter({ $0.rawValue == indiv }).first else {
                    logger.error("ClientPacketDispatcher: invalid team \(indiv)")
                    return
                }
                let prefix = "\(sender.team.letter)\(sender.slot)->\(destTeam.prefix): "
                let spMessage = MakePacket.spMessage(message: prefix + messageString, from: UInt8(sender.slot))
                for player in universe.players.filter({ $0.status != .free && $0.team.rawValue == indiv }) {
                    if player.transport != nil {
                        player.sendData(spMessage)
                    }
                }
            case 2: // MINDIV
                guard let player = universe.players[safe: indiv], player.slot == indiv else {
                    logger.error("ClientPacketDispatcher: invalid player \(indiv)")
                    return
                }
                let prefix = "\(sender.team.letter)\(sender.slot)->\(player.team.letter)\(player.slot): "
                let spMessage = MakePacket.spMessage(message: prefix + messageString, from: UInt8(sender.slot))
                if player.transport != nil {
                    player.sendData(spMessage)
                }
            default:
                logger.error("ClientPacketDispatcher: unexpected message group \(group)")
            }

        case 2: // CP_SPEED
            let speed = Int(data[1])
            logger.debug("CP_SPEED \(speed)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedCpSpeed(speed: speed)

        case 3: // CP_DIRECTION
            let direction = Int(data[1])
            logger.debug("CP_DIRECTION \(direction)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedCpDirection(netrekDirection: direction)

        case 4: // CP_LASER
            let direction = data[1]
            logger.debug("CP_LASER direction \(direction)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.fireLaser(direction: direction)

        case 5: // CP_PLASMA
            let direction = Int(data[1])
            logger.debug("CP_PLASMA direction \(direction)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.firePlasma(direction: NetrekMath.directionNetrek2Radian(direction))

        case 6: // CP_TORP
            let direction = data[1]
            logger.debug("CP_TORP direction \(direction)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.fireTorpedo(direction: NetrekMath.directionNetrek2Radian(direction))

        case 7: // CP_QUIT
            logger.debug("CP_QUIT")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedCpQuit()

        case 8: // CP_LOGIN (not encrypted)
            let nameData = data.subdata(in: 4 ..< 4 + name_len)
            guard let name = getMessage(data: nameData) else {
                logger.error("CP_LOGIN: unable to decode name")
                return
            }
            let passwordData = data.subdata(in: 4 + name_len ..< 4 + name_len * 2)
            guard let password = getMessage(data: passwordData) else {
                logger.error("CP_LOGIN: unable to decode password")
                return
            }
            let userinfoData = data.subdata(in: 4 + name_len * 2 ..< 4 + name_len * 3)
            guard let userinfo = getMessage(data: userinfoData) else {
                logger.error("CP_LOGIN: unable to decode userinfo")
                return
            }
            logger.debug("CP_LOGIN name \(name) userinfo \(userinfo)")
            if let player = universe.player(transport: transport) {
                player.receivedNetwork()
                player.receivedCpLogin(name: name, password: password, userinfo: userinfo)
            }

        case 9: // CP_OUTFIT
            let teamInt = Int(data[1])
            let shipInt = Int(data[2])
            logger.debug("CP_OUTFIT team \(teamInt) ship \(shipInt)")
            let team: Team
            switch teamInt {
            case 0: team = .federation
            case 1: team = .roman
            case 2: team = .kazari
            case 3: team = .orion
            default:
                logger.error("CP_OUTFIT: invalid team \(teamInt)")
                return
            }
            var shipOptional: ShipType? = nil
            for possibleShip in ShipType.allCases {
                if shipInt == possibleShip.rawValue {
                    shipOptional = possibleShip
                }
            }
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            guard let ship = shipOptional else {
                logger.error("CP_OUTFIT: invalid ship type \(shipInt)")
                return
            }
            _ = player.receivedCpOutfit(team: team, ship: ship)

        case 10: // CP_WAR
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "On this server, you are always at war")

        case 11: // CP_PRACTR
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "Practice robot not implemented")

        case 12: // CP_SHIELD
            let state = Int(data[1])
            logger.debug("CP_SHIELD state \(state)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedCpShield(up: state == 1)

        case 13: // CP_REPAIR
            let state = Int(data[1])
            logger.debug("CP_REPAIR state \(state)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            if state == 1 {
                player.receivedRepair(true)
                player.sendMessage(message: "Damage control parties to all decks!")
            } else {
                player.receivedRepair(false)
                player.sendMessage(message: "Secure from damage control operations")
            }

        case 14: // CP_ORBIT
            logger.debug("CP_ORBIT")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.enterOrbit()

        case 15: // CP_PLANLOCK
            let planetNum = Int(data[1])
            logger.debug("CP_PLANLOCK planet \(planetNum)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedPlanetLock(planetID: planetNum)

        case 16: // CP_PLAYLOCK
            let playerNum = Int(data[1])
            logger.debug("CP_PLAYLOCK player \(playerNum)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedPlayerLock(playerID: playerNum)

        case 17: // CP_BOMB
            logger.debug("CP_BOMB")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedCpBomb()

        case 18: // CP_BEAM
            let state = Int(data[1])
            logger.debug("CP_BEAM state \(state)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            switch state {
            case 1: player.receivedCbBeam(up: true)
            case 2: player.receivedCbBeam(up: false)
            default: logger.error("CP_BEAM: unexpected state \(state)")
            }

        case 19: // CP_CLOAK
            let state = Int(data[1])
            logger.debug("CP_CLOAK state \(state)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.activateCloak(state == 1)

        case 20: // CP_DET_TORPS
            logger.debug("CP_DET_TORPS")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedDetTorp()

        case 21: // CP_DET_MYTORP
            logger.debug("CP_DET_MYTORP")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedDetMyTorp()

        case 22: // CP_COPILOT
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "CP_COPILOT not implemented on this server")

        case 23: // CP_REFIT
            let shipInt = Int(data[1])
            logger.debug("CP_REFIT ship \(shipInt)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            var newShipOptional: ShipType? = nil
            for shipType in ShipType.allCases {
                if shipType.rawValue == shipInt {
                    newShipOptional = shipType
                }
            }
            guard let newShip = newShipOptional else {
                player.sendMessage(message: "CP_REFIT error invalid ship type \(shipInt)")
                return
            }
            player.receivedCpRefit(ship: newShip)

        case 24: // CP_TRACTOR
            let state = Int(data[1])
            let playerNum = Int(data[2])
            logger.debug("CP_TRACTOR state \(state) player \(playerNum)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedCpTractor(state: state, target: playerNum, mode: .tractor)

        case 25: // CP_REPRESS
            let state = Int(data[1])
            let playerNum = Int(data[2])
            logger.debug("CP_REPRESS state \(state) player \(playerNum)")
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.receivedCpTractor(state: state, target: playerNum, mode: .pressor)

        case 26: // CP_COUP
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "CP_COUP not implemented on this server")

        case 27: // CP_SOCKET — no-op for in-process (player already registered)
            logger.debug("CP_SOCKET (ignored, player pre-registered)")

        case 28: // CP_OPTIONS
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "CP_OPTIONS not implemented on this server")

        case 29: // CP_BYE
            logger.debug("CP_BYE")
            guard let player = universe.player(transport: transport) else { return }
            player.sendMessage(message: "Goodbye!")
            player.flush()
            player.reset()
            transport.disconnect()

        case 30: // CP_DOCKPERM
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "CP_DOCKPERM not implemented on this server")

        case 31: // CP_UPDATES — ignored
            break

        case 32: // CP_RESETSTATS
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "CP_RESETSTATS not implemented on this server")

        case 33: // CP_RESERVED
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()

        case 34: // CP_SCAN
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "CP_SCAN not implemented on this server")

        case 35: // CP_UDP_REQ
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "CP_UDP_REQ not implemented on this server")

        case 36: // CP_SEQUENCE (UDP only)
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()

        case 37: // CP_RSA_KEY
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()

        case 38: // CP_PLANET
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()

        case 42: // CP_PING
            logger.trace("CP_PING received")

        case 43: // CP_S_REQ
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()
            player.sendMessage(message: "Short packets not implemented on this server")

        case 44: // CP_SHORT_THRESHOLD
            guard let player = universe.player(transport: transport) else { return }
            player.receivedNetwork()

        case 60: // CP_FEATURE
            let featureType = Int(data[1])
            let arg1 = Int(data[2])
            let arg2 = Int(data[3])
            let nameData = data.subdata(in: 8 ..< 8 + 80)
            let nameString = getMessage(data: nameData) ?? "unknown"
            logger.debug("CP_FEATURE type \(featureType) arg1 \(arg1) arg2 \(arg2) name \(nameString)")
            // A client that asks for SHIP_CAP gets every class's limits,
            // as from a classic server, so its max speed key and status
            // panel use this server's values.
            if nameString == "SHIP_CAP", let player = universe.player(transport: transport) {
                for ship in ShipType.allCases {
                    player.sendData(MakePacket.spShipCap(ship: ship))
                }
            }

        default:
            logger.error("ClientPacketDispatcher: unknown packet type \(type)")
        }
    }
}
