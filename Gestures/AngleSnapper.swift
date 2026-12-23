import Foundation
import SwiftUI

/// Magnetic and step-based angle snapping rules for rotating the ruler.
enum AngleSnapper {
    /// Angles (in degrees) that gently attract the ruler during free rotation.
    static let magneticTargetsDegrees: [Double] = [0, 45, 90, 135, 180, 225, 270, 315]

    /// How close (in degrees) the ruler must be to a target before snapping magnetically.
    static let magneticThresholdDegrees: Double = 3.5

    /// Fixed increment (in degrees) used when holding Shift while rotating.
    static let strictStepDegrees: Double = 15.0

    /// Normalizes an angle in degrees to `[0, 360)`.
    static func normalizeDegrees(_ degrees: Double) -> Double {
        let remainder = degrees.truncatingRemainder(dividingBy: 360.0)
        return remainder < 0 ? remainder + 360.0 : remainder
    }

    /// Returns a snapped `Angle` and whether snapping occurred.
    static func snappedAngle(fromRadians radians: Double, forceStepSnap: Bool) -> (angle: Angle, didSnap: Bool) {
        let rawDegrees = normalizeDegrees(radians * 180.0 / .pi)

        if forceStepSnap {
            let stepped = (rawDegrees / strictStepDegrees).rounded() * strictStepDegrees
            return (.degrees(normalizeDegrees(stepped)), true)
        }

        for target in magneticTargetsDegrees {
            let delta = shortestAngularDistance(from: rawDegrees, to: target)
            if abs(delta) <= magneticThresholdDegrees {
                return (.degrees(target), true)
            }
        }

        return (.degrees(rawDegrees), false)
    }

    /// Formats an angle cleanly in `[-180°, 180°]` for the live readout.
    static func displayDegrees(for angle: Angle) -> Double {
        var degrees = normalizeDegrees(angle.degrees)
        if degrees > 180.0 {
            degrees -= 360.0
        }
        return abs(degrees) < 0.05 ? 0.0 : degrees
    }

    private static func shortestAngularDistance(from a: Double, to b: Double) -> Double {
        var diff = b - a
        while diff < -180.0 { diff += 360.0 }
        while diff > 180.0 { diff -= 360.0 }
        return diff
    }
}
