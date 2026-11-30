//
//  Globals.swift
//  NetrekServer
//
//  Created by Darrell Root on 5/31/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
// 

import Foundation

public struct Globals {
    public static let PORT = 2592
    //static let NAME_LEN = 16
    public static let WARP1 = 200.0 // netrek units moved per second at warp 1
    public static let GalaxyWidth = 100000.0
    
    public static let GhostbustTimer = 300.0
    public static let MaxPlayingTime = 60.0 * 60.0 * 24.0 // 1 day
}
/* TODO
 #define CP_PING_RESPONSE        42              /* client response */
 #define CP_S_MESSAGE    45              /* vari. Message Packet */
 #define CP_S_RESERVED   46
 #define CP_S_DUMMY      47
 
 */
