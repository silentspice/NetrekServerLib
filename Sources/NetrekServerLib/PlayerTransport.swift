//
//  PlayerTransport.swift
//  NetrekServerLib
//

import Foundation

/// Protocol abstracting network I/O for a player connection.
/// The server executable provides an NIO-based implementation.
/// Training missions provide an in-process implementation.
public protocol PlayerTransport: AnyObject {
    func send(_ data: Data)
    func flush()
    func disconnect()
}
