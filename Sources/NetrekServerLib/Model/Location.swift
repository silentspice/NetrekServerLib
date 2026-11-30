//
//  Location.swift
//  netrek-server-swift
//
//  Created by Darrell Root on 7/16/20.
//

import Foundation

public struct Location: Thing {
    public var positionX: Double
    public var positionY: Double

    public init(positionX: Double, positionY: Double) {
        self.positionX = positionX
        self.positionY = positionY
    }
}
