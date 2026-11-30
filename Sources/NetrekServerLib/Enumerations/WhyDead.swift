//
//  Weapon.swift
//  NetrekServer
//
//  Created by Darrell Root on 7/3/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
//
//  Some rules and values here follow the classic Netrek server
//  (quozl/netrek-server); its copyright notices are in NOTICE.md.
// 

import Foundation
/// Why a ship died: the `whydead` field of SP_PLAYER_STATUS. The values
/// are the classic server's (quozl/netrek-server include/struct.h, KQUIT
/// and on), so a client can name the cause of any death (SSS-224).
public enum WhyDead: Int {
    case none = 0           // KLOGIN: never died this life
    case quit = 1           // KQUIT
    case torpedo = 2        // KTORP
    case laser = 3          // KPHASER
    case planet = 4         // KPLANET
    case explosion = 5      // KSHIP: another ship's explosion
    case daemon = 6         // KDAEMON: the server is shutting down
    case winner = 7         // KWINNER: someone conquered the galaxy
    case ghost = 8          // KGHOST
    case genocide = 9       // KGENOCIDE: the team lost its last planet
    case providence = 10    // KPROVIDENCE: the server removed or reset the ship
    case plasma = 11        // KPLASMA
    case tournEnd = 12      // KTOURNEND
    case over = 13          // KOVER
    case tournStart = 14    // KTOURNSTART: reset for the start of a new game
    case badBinary = 15     // KBADBIN
    /// Not a classic code and never sent: det'd torpedoes kill with `.torpedo`.
    case detTorp = 16
}
