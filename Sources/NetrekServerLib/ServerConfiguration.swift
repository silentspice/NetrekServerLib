//
//  ServerConfiguration.swift
//  NetrekServerLib
//

import Foundation
import Logging

public enum GameStyle: String, Codable, CaseIterable {
    case bronco
    case empire
}

public class ServerConfiguration {
    public var gameStyle: GameStyle
    public var directory: String
    public var domainName: String?
    public var debug: Bool
    /// Sent on connect as one SP_MOTD packet per line, in order. Empty sends no MOTD.
    public var motdLines: [String]
    /// Whether everyone is told "<name> joined game in slot <n>" when a player logs in.
    public var announcesJoins: Bool
    /// Whether a player is told "Launching ship from your homeworld ..." when they outfit.
    public var announcesLaunch: Bool
    /// Whether the galaxy is kept in `netrek.planets` in `directory`: loaded
    /// when a Universe is made and saved once a minute while it runs. The
    /// standalone server keeps it on, so its galaxy survives a restart. An
    /// embedded server that starts every game fresh turns it off (SSS-296).
    public var persistsPlanets: Bool
    /// Whether named logins are checked against, and added to, the user
    /// database in `directory`. The standalone server keeps it on, so a
    /// name is a character with a password, rank and stats. An embedded
    /// single-player server turns it off: a named login then plays under
    /// that name with no password, and nothing is saved, as a guest is
    /// (SSS-307).
    public var keepsUsers: Bool

    /// The greeting names no contact address (SSS-337).
    public static let defaultMotdLines = ["Experimental Swift Netrek Server version 0.5-alpha"]

    public init(
        gameStyle: GameStyle = .empire,
        directory: String = NSTemporaryDirectory() + "netrek",
        domainName: String? = nil,
        debug: Bool = false,
        motdLines: [String] = ServerConfiguration.defaultMotdLines,
        announcesJoins: Bool = true,
        announcesLaunch: Bool = true,
        persistsPlanets: Bool = true,
        keepsUsers: Bool = true
    ) {
        self.gameStyle = gameStyle
        self.directory = directory
        self.domainName = domainName
        self.debug = debug
        self.motdLines = motdLines
        self.announcesJoins = announcesJoins
        self.announcesLaunch = announcesLaunch
        self.persistsPlanets = persistsPlanets
        self.keepsUsers = keepsUsers
    }
}

/// Module-level configuration, set before creating Universe
public var serverConfiguration = ServerConfiguration()

/// Module-level logger
public var logger = Logger(label: "net.networkmom.netrek-server-swift")

/// Module-level Universe singleton, created by the host application
public var universe = Universe()
