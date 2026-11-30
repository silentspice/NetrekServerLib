//
//  GameDirector.swift
//  NetrekServerLib
//
//  The hook for a game that is not the classic multiplayer game, such as a
//  training mission (SSS-335). The server owns the rules; a director only
//  sets up the game, adds its own robots and watches how it goes.
//

import Foundation

/// Runs a game that is not the classic multiplayer game: a training
/// mission, for example. Set one as `Universe.director`. With none set
/// (the default) the server is the classic multiplayer server.
///
/// While a director is set, the server:
/// - leaves the robots to the director: the empire and bronco robot fill
///   doesn't run
/// - lets a ship launch as a starbase without the kills and the refit
/// - skips the stats report and the promotion check
/// - sends no "Admiralty" line at launch
/// - never ghostbusts a human for being idle or playing too long
///
/// All calls come on the game's own thread, the one that runs
/// `Universe.timerFired()`.
public protocol GameDirector: AnyObject {

    /// True while the game is being played; false once it has been won,
    /// lost or has ended. While true, a human whose ship is destroyed flies
    /// again in the same ship two seconds after it is dead, instead of
    /// going back to the outfit screen. A robot's own code decides when a
    /// robot flies again.
    var isActive: Bool { get }

    /// The planet a human's ship appears near, within 3,000 on each axis,
    /// at the start and after every death; nil for near the homeworld, as
    /// in a classic game. Robots are not affected (see
    /// `Robot.entryPosition(for:)`).
    var playerStartPlanet: Int? { get }

    /// Called once a second, after every player (and so every robot) has
    /// had its own once-a-second update. The director adds or removes its
    /// robots and checks how the game is going here.
    func secondTimerFired(universe: Universe)

    /// `player`'s ship was destroyed. `attacker` is the ship credited with
    /// the kill, or nil when there is none (a planet, for example).
    func playerDestroyed(_ player: Player, attacker: Player?)

    /// `player` beamed one army down onto `planet`, a planet of its own team.
    func armyDelivered(by player: Player, to planet: Planet)
}
