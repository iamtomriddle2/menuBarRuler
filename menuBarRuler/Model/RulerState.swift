import Foundation
import SwiftUI

/// Observable model holding all live state for the on-screen ruler.
@Observable
@MainActor
final class RulerState {
    static let defaultLengthMM: Double = 150.0
    static let minLengthMM: Double = 30.0
    static let maxLengthMM: Double = 500.0
    static let rulerThicknessPoints: CGFloat = 68.0
    static let handleDiameterPoints: CGFloat = 24.0
    static let bannerTopOffset: CGFloat = 44.0
    static let bannerRegionSize = CGSize(width: 640, height: 70)
    /// Gap kept between the ruler and the usable screen edges. Zero lets the ruler sit flush
    /// against the menu bar, the Dock, and the sides of the screen.
    static let screenMarginPoints: CGFloat = 0.0

    /// Allowed ruler opacity levels: 0 is fully transparent, 10 is fully opaque.
    static let opacityLevelRange: ClosedRange<Int> = 0...10
    static let defaultOpacityLevel: Int = 7

    var isVisible: Bool = false
    var unit: MeasurementUnit = .centimeters

    /// User-adjustable ruler body opacity on a 0...10 scale (10 = opaque).
    var opacityLevel: Int = RulerState.defaultOpacityLevel {
        didSet {
            let clamped = min(max(opacityLevel, Self.opacityLevelRange.lowerBound), Self.opacityLevelRange.upperBound)
            if clamped != opacityLevel { opacityLevel = clamped }
        }
    }

    /// Opacity of the ruler body fill as a 0.0...1.0 value.
    var bodyOpacity: Double {
        Double(opacityLevel) / Double(Self.opacityLevelRange.upperBound)
    }

    /// Which long edge carries the markings.
    var tickEdge: TickEdge = .top

    /// Overlay-local position of the ruler's center (origin at the top-left of the target screen
    /// overlay). The ruler rotates around this point and lengthens or shortens symmetrically
    /// about it.
    var origin: CGPoint = CGPoint(x: 160, y: 260)

    /// Clockwise rotation around `origin` (the center of the ruler).
    var angle: Angle = .zero

    /// Physical length of the ruler along its measuring edge in millimeters.
    var lengthMillimeters: Double = RulerState.defaultLengthMM

    /// Indicates whether the current angle is magnetically snapped to a guide angle.
    var isSnappedToGuide: Bool = false

    /// Allows temporarily dismissing the uncalibrated banner for the current session.
    var isBannerDismissed: Bool = false

    /// Current target screen's physical metrics and calibration metadata.
    var displayMetrics: DisplayMetrics

    init(displayMetrics: DisplayMetrics) {
        self.displayMetrics = displayMetrics
    }

    var pointsPerMillimeter: Double {
        displayMetrics.pointsPerMillimeter
    }

    /// Rendered length of the ruler in AppKit/SwiftUI points on the current display.
    var lengthPoints: CGFloat {
        CGFloat(lengthMillimeters * pointsPerMillimeter)
    }

    /// Converts a point in ruler-body space (where `(0, 0)` is the body's top-left corner)
    /// into overlay-local coordinates, rotating around the ruler's center.
    func localToOverlay(_ point: CGPoint) -> CGPoint {
        let radians = angle.radians
        let cosA = cos(radians)
        let sinA = sin(radians)
        let dx = point.x - lengthPoints / 2
        let dy = point.y - Self.rulerThicknessPoints / 2
        return CGPoint(
            x: origin.x + dx * cosA - dy * sinA,
            y: origin.y + dx * sinA + dy * cosA
        )
    }

    /// Centers the ruler horizontally at 0° within the given overlay size.
    func resetPosition(for bounds: CGSize) {
        angle = .zero
        isSnappedToGuide = false
        lengthMillimeters = min(
            Self.defaultLengthMM,
            max(Self.minLengthMM, Double(max(0, bounds.width - 120)) / pointsPerMillimeter)
        )
        let centerY = max(
            Self.screenMarginPoints + 40 + Self.rulerThicknessPoints / 2,
            bounds.height / 2.0
        )
        origin = CGPoint(x: bounds.width / 2.0, y: centerY)
        constrainToBounds(bounds)
    }

    /// Updates rotation around the ruler's center, applying magnetic or Shift-forced snapping.
    func updateAngle(radians: Double, forceStepSnap: Bool) {
        let snapped = AngleSnapper.snappedAngle(fromRadians: radians, forceStepSnap: forceStepSnap)
        angle = snapped.angle
        isSnappedToGuide = snapped.didSnap
    }

    /// Longest ruler (in points) that still fits entirely inside `bounds` at `angle`.
    /// Keeping the whole body on-screen keeps the ruler (and the handles built into it) reachable.
    static func maxLengthPoints(atAngle angle: Angle, within bounds: CGSize) -> CGFloat {
        let radians = angle.radians
        let cosA = abs(cos(radians))
        let sinA = abs(sin(radians))
        let availableWidth = bounds.width - 2 * screenMarginPoints
        let availableHeight = bounds.height - 2 * screenMarginPoints
        var limit = CGFloat.greatestFiniteMagnitude
        if cosA > 1e-9 {
            limit = min(limit, (availableWidth - rulerThicknessPoints * sinA) / cosA)
        }
        if sinA > 1e-9 {
            limit = min(limit, (availableHeight - rulerThicknessPoints * cosA) / sinA)
        }
        return max(0, limit)
    }

    /// Updates ruler length from a point distance measured along the ruler axis, never letting
    /// the ruler grow past the screen.
    func updateLength(points: CGFloat, within bounds: CGSize) {
        let proposedMM = Double(points) / pointsPerMillimeter
        let fitMM = Double(Self.maxLengthPoints(atAngle: angle, within: bounds)) / pointsPerMillimeter
        lengthMillimeters = max(Self.minLengthMM, min(Self.maxLengthMM, fitMM, proposedMM))
    }

    /// Shortens the ruler if it no longer fits the screen at its current angle (for example
    /// after rotating a long ruler), then clamps its position onto the screen.
    func constrainToBounds(_ bounds: CGSize) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let fitMM = Double(Self.maxLengthPoints(atAngle: angle, within: bounds)) / pointsPerMillimeter
        if lengthMillimeters > fitMM {
            lengthMillimeters = max(Self.minLengthMM, fitMM)
        }
        clampOrigin(within: bounds)
    }

    // MARK: - Step adjustments (VoiceOver and keyboard-style controls)

    /// Turns the ruler by `degrees`, landing on a 15° step.
    func stepAngle(byDegrees degrees: Double, within bounds: CGSize) {
        updateAngle(radians: (angle.degrees + degrees) * .pi / 180, forceStepSnap: true)
        constrainToBounds(bounds)
    }

    /// Lengthens or shortens the ruler about its center by `millimeters`.
    func stepLength(byMillimeters millimeters: Double, within bounds: CGSize) {
        updateLength(points: lengthPoints + CGFloat(millimeters * pointsPerMillimeter), within: bounds)
        constrainToBounds(bounds)
    }

    /// Moves the ruler by a fixed distance, keeping it on screen.
    func nudge(dx: CGFloat, dy: CGFloat, within bounds: CGSize) {
        origin = CGPoint(x: origin.x + dx, y: origin.y + dy)
        constrainToBounds(bounds)
    }

    /// Spoken summary of the ruler's current length and rotation.
    var accessibilityDescription: String {
        let degrees = Int(AngleSnapper.displayDegrees(for: angle).rounded())
        return "\(unit.format(millimeters: lengthMillimeters)) long, rotated \(degrees) degrees"
    }

    /// Whether a point (overlay coordinates) is over something the user can interact with:
    /// the ruler (handles are built into it) or the warning banner. Everywhere else, clicks
    /// should pass through to the apps underneath.
    func isInteractive(at point: CGPoint, in bounds: CGSize) -> Bool {
        // Ruler body: undo the rotation around the center and test against the unrotated rectangle.
        let radians = angle.radians
        let dx = point.x - origin.x
        let dy = point.y - origin.y
        let localX = dx * cos(radians) + dy * sin(radians) + lengthPoints / 2
        let localY = -dx * sin(radians) + dy * cos(radians) + Self.rulerThicknessPoints / 2
        if localX >= 0, localX <= lengthPoints, localY >= 0, localY <= Self.rulerThicknessPoints {
            return true
        }

        // Warning banner (approximate region while it is showing)
        if !displayMetrics.isCalibrated && !isBannerDismissed {
            let region = CGRect(
                x: (bounds.width - Self.bannerRegionSize.width) / 2,
                y: Self.bannerTopOffset,
                width: Self.bannerRegionSize.width,
                height: Self.bannerRegionSize.height
            )
            if region.contains(point) { return true }
        }
        return false
    }

    /// Clamps `origin` so the ruler stays on the target screen and cannot be dragged
    /// onto an external monitor.
    func clampOrigin(within bounds: CGSize) {
        guard bounds.width > 0, bounds.height > 0 else { return }

        let margin = Self.screenMarginPoints
        let corners = [
            localToOverlay(CGPoint(x: 0, y: 0)),
            localToOverlay(CGPoint(x: lengthPoints, y: 0)),
            localToOverlay(CGPoint(x: 0, y: Self.rulerThicknessPoints)),
            localToOverlay(CGPoint(x: lengthPoints, y: Self.rulerThicknessPoints))
        ]

        let minX = corners.map(\.x).min() ?? origin.x
        let maxX = corners.map(\.x).max() ?? origin.x
        let minY = corners.map(\.y).min() ?? origin.y
        let maxY = corners.map(\.y).max() ?? origin.y

        var deltaX: CGFloat = 0
        var deltaY: CGFloat = 0

        if (maxX - minX) <= (bounds.width - 2 * margin) {
            if minX < margin { deltaX = margin - minX }
            else if maxX > bounds.width - margin { deltaX = (bounds.width - margin) - maxX }
        } else {
            // If a long rotated ruler exceeds the screen width, keep its center inside bounds.
            let clampedX = min(max(origin.x, margin), bounds.width - margin)
            deltaX = clampedX - origin.x
        }

        if (maxY - minY) <= (bounds.height - 2 * margin) {
            if minY < margin { deltaY = margin - minY }
            else if maxY > bounds.height - margin { deltaY = (bounds.height - margin) - maxY }
        } else {
            let clampedY = min(max(origin.y, margin), bounds.height - margin)
            deltaY = clampedY - origin.y
        }

        origin = CGPoint(x: origin.x + deltaX, y: origin.y + deltaY)
    }

    /// Replaces display metrics (for example after changing scaling mode or monitors)
    /// and keeps the ruler inside the updated screen bounds.
    func updateDisplayMetrics(_ metrics: DisplayMetrics) {
        let previousCalibrated = displayMetrics.isCalibrated
        displayMetrics = metrics
        if metrics.isCalibrated != previousCalibrated {
            isBannerDismissed = false
        }
        constrainToBounds(metrics.visibleFrame.size)
    }
}
