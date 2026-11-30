//
//  User.swift
//  NetrekServer
//
//  Created by Darrell Root on 6/23/20.
//  Copyright © 2020 Darrell Root. All rights reserved.
// 

import Foundation
import Crypto

public class User: Codable {

    public enum CodingKeys: String, CodingKey {
        case version
        case saveToDatabase
        case name
        case password256Hash
        case userinfo
        case rank
        case tKills
        case tLosses
        case overallKills
        case overallLosses
        case tPlanets
        case tArmies
        case sbKills
        case sbLosses
        case intramuralArmies
        case intramuralPlanets
        case maxKills
        case sbMaxKills
        case tournamentTicks // seconds
    }
    // user names starting with "guest" should not be saved in permanent storage.  See player.receivedCpLogin()
    public static var guestID = 1
    
    public var version: Int = 2
    public var saveToDatabase: Bool
    public var needSpPlLogin = true
    public var name: String {
        didSet {
            self.needSpPlLogin = true
        }
    }
    //var password: String // version 1
    public var password256Hash: String // SHA256.description added version 2
    public var userinfo: String {
        didSet {
            self.needSpPlLogin = true
        }
    }
    public var rank: Rank = .ensign
    
    //the entries below are long-term stats
    public var tKills = 0
    public var tLosses = 0
    public var overallKills = 0
    public var overallLosses = 0
    public var tPlanets = 0
    public var tArmies = 0
    public var sbKills = 0
    public var sbLosses = 0
    public var intramuralArmies = 0
    public var intramuralPlanets = 0
    public var maxKills = 0.0
    public var sbMaxKills = 0.0
    
    public var tournamentTicks = 1  //start at 1 to avoid division by zero, measure in seconds
    
    public var rawOffense: Double {
        return Double(tKills) / Double(tournamentTicks)
    }
    public var rawBombing: Double {
        return Double(tArmies) / Double(tournamentTicks)
    }
    public var rawPlanets: Double {
        return Double(tPlanets) / Double(tournamentTicks)
    }
    public var offense: Double {
        return rawOffense / universe.userDatabase.cachedAverageOffense
    }
    public var bombing: Double {
        return rawBombing / universe.userDatabase.cachedAverageBombing
    }
    public var planets: Double {
        return rawPlanets / universe.userDatabase.cachedAveragePlanets
    }
    
    public var DI: Double {
        return (offense + bombing + planets) * Double(tournamentTicks) / 3600.0
    }
    
    public init(name: String, password256Hash: String, userinfo: String) {
        self.name = name
        self.saveToDatabase = true
        self.password256Hash = password256Hash
        self.userinfo = userinfo
    
    }
    public init(name: String, saveToDatabase: Bool, userinfo: String) {
        self.name = name
        self.saveToDatabase = false
        self.password256Hash = ""
        self.userinfo = userinfo
    }
    
    public func considerPromotion() -> Bool {
        //returns true if promoted
        let DI = self.DI
        let rating = self.offense + self.bombing + self.planets
        switch self.rank {
        
        case .ensign:
            if DI >= 2.0 && rating >= 1 {
                self.rank = .lieutenant
                return true
            }
            if DI >= 4.0 && rating > 0 {
                self.rank = .lieutenant
                return true
            }
        case .lieutenant:
            if DI >= 8.0 && rating >= 2 {
                self.rank = .ltcmdr
                return true
            }
            if DI >= 16.0 && rating > 1 {
                self.rank = .ltcmdr
                return true
            }
            if DI >= 32.0 && rating > 0 {
                self.rank = .ltcmdr
                return true
            }
        case .ltcmdr:
            if DI >= 24.0 && rating >= 3 {
                self.rank = .commander
                return true
            }
            if DI >= 48.0 && rating > 2 {
                self.rank = .commander
                return true
            }
            if DI >= 96.0 && rating > 1 {
                self.rank = .commander
                return true
            }
        case .commander:
            if DI >= 60.0 && rating >= 4 {
                self.rank = .captain
                return true
            }
            if DI >= 120.0 && rating > 3 {
                self.rank = .captain
                return true
            }
            if DI >= 240.0 && rating > 2 {
                self.rank = .captain
                return true
            }
        case .captain:
            if DI >= 100.0 && rating >= 5 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 200.0 && rating > 4 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 400.0 && rating > 3 {
                self.rank = .fleetCaptain
                return true
            }

        case .fleetCaptain:
            if DI >= 150.0 && rating >= 6 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 300.0 && rating > 5 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 600.0 && rating > 4 {
                self.rank = .fleetCaptain
                return true
            }

        case .commodore:
            if DI >= 210.0 && rating >= 7 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 420.0 && rating > 6 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 840.0 && rating > 5 {
                self.rank = .fleetCaptain
                return true
            }

        case .rearAdmiral:
            if DI >= 320.0 && rating >= 8 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 640.0 && rating > 7 {
                self.rank = .fleetCaptain
                return true
            }
            if DI >= 1280.0 && rating > 6 {
                self.rank = .fleetCaptain
                return true
            }

        case .admiral:
            break
        }
        return false
    }
    public required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        version = 2
        saveToDatabase = try values.decode(Bool.self, forKey: .saveToDatabase)
        name = try values.decode(String.self, forKey: .name)
        password256Hash = try values.decode(String.self, forKey: .password256Hash)
        userinfo = try values.decode(String.self, forKey: .userinfo)
        rank = try values.decode(Rank.self, forKey: .rank)
        tKills = try values.decode(Int.self, forKey: .tKills)
        tLosses = try values.decode(Int.self, forKey: .tLosses)
        overallKills = try values.decode(Int.self, forKey: .overallKills)
        overallLosses = try values.decode(Int.self, forKey: .overallLosses)
        tPlanets = try values.decode(Int.self, forKey: .tPlanets)
        tArmies = try values.decode(Int.self, forKey: .tArmies)
        sbKills = try values.decode(Int.self, forKey: .sbKills)
        intramuralArmies = try values.decode(Int.self, forKey: .intramuralArmies)
        intramuralPlanets = try values.decode(Int.self, forKey: .intramuralPlanets)
        maxKills = try values.decode(Double.self, forKey: .maxKills)
        sbMaxKills = try values.decode(Double.self, forKey: .sbMaxKills)
        tournamentTicks = try values.decode(Int.self, forKey: .tournamentTicks)
        
    }

}
