import XCTest
@testable import NetrekServerLib

final class NetrekMathTests: XCTestCase {

    // MARK: - Distance

    func testDistanceSamePoint() {
        let a = Location(positionX: 5000, positionY: 5000)
        let b = Location(positionX: 5000, positionY: 5000)
        XCTAssertEqual(NetrekMath.distance(a, b), 0.0, accuracy: 0.01)
    }

    func testDistanceHorizontal() {
        let a = Location(positionX: 0, positionY: 0)
        let b = Location(positionX: 3000, positionY: 0)
        XCTAssertEqual(NetrekMath.distance(a, b), 3000.0, accuracy: 0.01)
    }

    func testDistanceVertical() {
        let a = Location(positionX: 0, positionY: 0)
        let b = Location(positionX: 0, positionY: 4000)
        XCTAssertEqual(NetrekMath.distance(a, b), 4000.0, accuracy: 0.01)
    }

    func testDistanceDiagonal() {
        let a = Location(positionX: 0, positionY: 0)
        let b = Location(positionX: 3000, positionY: 4000)
        XCTAssertEqual(NetrekMath.distance(a, b), 5000.0, accuracy: 0.01)
    }

    // MARK: - Angle
    // angle() uses atan2(-dy, dx): radian 0 = right, π/2 = up, π = left, 3π/2 = down

    func testAngleRight() {
        let origin = Location(positionX: 0, positionY: 0)
        let target = Location(positionX: 1000, positionY: 0)
        let angle = NetrekMath.angle(origin: origin, target: target)
        // Right = 0 radians (or 2π, but atan2 returns 0 for this case)
        XCTAssertEqual(angle, 0.0, accuracy: 0.01)
    }

    func testAngleUp() {
        let origin = Location(positionX: 0, positionY: 0)
        let target = Location(positionX: 0, positionY: -1000)
        let angle = NetrekMath.angle(origin: origin, target: target)
        // Up (negative Y) = π/2
        XCTAssertEqual(angle, Double.pi / 2, accuracy: 0.01)
    }

    func testAngleDown() {
        let origin = Location(positionX: 0, positionY: 0)
        let target = Location(positionX: 0, positionY: 1000)
        let angle = NetrekMath.angle(origin: origin, target: target)
        // Down (positive Y) = 3π/2
        XCTAssertEqual(angle, 3 * Double.pi / 2, accuracy: 0.01)
    }

    func testAngleLeft() {
        let origin = Location(positionX: 0, positionY: 0)
        let target = Location(positionX: -1000, positionY: 0)
        let angle = NetrekMath.angle(origin: origin, target: target)
        // Left = π
        XCTAssertEqual(angle, Double.pi, accuracy: 0.01)
    }

    // MARK: - Direction Conversion
    // Netrek 0 = up (π/2 rad), 64 = right (0/2π rad), 128 = down (3π/2 rad), 192 = left (π rad)

    func testNetrekDirectionUp() {
        let radian = NetrekMath.directionNetrek2Radian(UInt8(0))
        XCTAssertEqual(radian, Double.pi / 2, accuracy: 0.01)
    }

    func testNetrekDirectionDown() {
        let radian = NetrekMath.directionNetrek2Radian(UInt8(128))
        XCTAssertEqual(radian, 3 * Double.pi / 2, accuracy: 0.01)
    }

    func testNetrekDirectionLeft() {
        let radian = NetrekMath.directionNetrek2Radian(UInt8(192))
        XCTAssertEqual(radian, Double.pi, accuracy: 0.01)
    }

    func testRadianToNetrekCardinals() {
        // Up (π/2) → Netrek 0
        XCTAssertEqual(NetrekMath.directionRadian2Netrek(Double.pi / 2), 0)
        // Down (3π/2) → Netrek 128
        XCTAssertEqual(NetrekMath.directionRadian2Netrek(3 * Double.pi / 2), 128)
        // Left (π) → Netrek 192
        XCTAssertEqual(NetrekMath.directionRadian2Netrek(Double.pi), 192)
    }

    func testRadianToNetrekRoundTripCardinals() {
        // Test cardinal directions round-trip correctly
        for netrekDir in [0, 64, 128, 192] {
            let radian = NetrekMath.directionNetrek2Radian(UInt8(netrekDir))
            let back = NetrekMath.directionRadian2Netrek(radian)
            XCTAssertEqual(Int(back), netrekDir, "Round trip failed for \(netrekDir)")
        }
    }

    // MARK: - Angle Diff

    func testAngleDiffSame() {
        let diff = NetrekMath.angleDiff(1.0, 1.0)
        XCTAssertEqual(diff, 0.0, accuracy: 0.01)
    }

    func testAngleDiffSmall() {
        let diff = NetrekMath.angleDiff(1.0, 1.5)
        XCTAssertEqual(diff, 0.5, accuracy: 0.01)
    }

    func testAngleDiffNegative() {
        let diff = NetrekMath.angleDiff(1.5, 1.0)
        XCTAssertEqual(diff, -0.5, accuracy: 0.01)
    }

    // MARK: - Angle Diff wraparound (SSS-278)

    func testAngleDiff_AcrossZero_GoesTheShortWay() {
        // From just below 2*pi to just above 0 is a small turn counterclockwise.
        XCTAssertEqual(NetrekMath.angleDiff(2 * Double.pi - 0.1, 0.1), 0.2, accuracy: 0.0001)
        XCTAssertEqual(NetrekMath.angleDiff(0.1, 2 * Double.pi - 0.1), -0.2, accuracy: 0.0001)
    }

    func testAngleDiff_MoreThanHalfARound_TurnsTheOtherWay() {
        // 0 to 3*pi/2 is a quarter turn clockwise, not three quarters the other way.
        XCTAssertEqual(NetrekMath.angleDiff(0, 3 * Double.pi / 2), -Double.pi / 2, accuracy: 0.0001)
        XCTAssertEqual(NetrekMath.angleDiff(3 * Double.pi / 2, 0), Double.pi / 2, accuracy: 0.0001)
    }

    func testAngleDiff_IsAlwaysWithinHalfATurn() {
        let step = Double.pi / 16
        for i in 0..<32 {
            for j in 0..<32 {
                let diff = NetrekMath.angleDiff(Double(i) * step, Double(j) * step)
                XCTAssertLessThanOrEqual(abs(diff), Double.pi + 0.0001, "\(i) \(j)")
            }
        }
    }

    func testAngleDiff_AFullTurnOut_StillComesBackWithinHalfATurn() {
        // The last correction took off pi where a full turn (2*pi) was
        // needed. Only inputs outside 0 ..< 2*pi reach it.
        let diff = NetrekMath.angleDiff(0, 3.5 * Double.pi)
        XCTAssertEqual(diff, -Double.pi / 2, accuracy: 0.0001)
    }
}
