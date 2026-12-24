import AppKit
import CoreGraphics
import SwiftUI
import Testing
@testable import menuBarRuler

@MainActor
struct RulerStateTests {
    private let bounds = CGSize(width: 1440, height: 900)

    private func makeState() -> RulerState {
        RulerState(displayMetrics: DisplayMetrics(
            pointsPerMillimeter: 5.0,
            isBuiltIn: true,
            visibleFrame: CGRect(origin: .zero, size: bounds),
            source: .edidFallback(reason: .externalDisplay)
        ))
    }

    private func corners(of state: RulerState) -> [CGPoint] {
        [
            state.localToOverlay(.zero),
            state.localToOverlay(CGPoint(x: state.lengthPoints, y: 0)),
            state.localToOverlay(CGPoint(x: 0, y: RulerState.rulerThicknessPoints)),
            state.localToOverlay(CGPoint(x: state.lengthPoints, y: RulerState.rulerThicknessPoints))
        ]
    }

    private func extent(of state: RulerState) -> (minX: CGFloat, maxX: CGFloat, minY: CGFloat, maxY: CGFloat) {
        let points = corners(of: state)
        return (
            points.map(\.x).min() ?? 0, points.map(\.x).max() ?? 0,
            points.map(\.y).min() ?? 0, points.map(\.y).max() ?? 0
        )
    }

    private func assertInsideBounds(_ state: RulerState) {
        let e = extent(of: state)
        let margin = RulerState.screenMarginPoints - 0.001
        #expect(e.minX >= margin && e.maxX <= bounds.width - margin)
        #expect(e.minY >= margin && e.maxY <= bounds.height - margin)
    }

    // MARK: - Geometry

    @Test("Length in points follows physical length and scale")
    func lengthPoints() {
        let state = makeState()
        state.lengthMillimeters = 100
        #expect(abs(state.lengthPoints - 500) < 0.001)
    }

    @Test("The ruler rotates around its center")
    func pivotIsCenter() {
        let state = makeState()
        state.lengthMillimeters = 20   // 100 pt
        state.origin = CGPoint(x: 100, y: 100)
        let mid = RulerState.rulerThicknessPoints / 2

        for degrees in [0.0, 30, 90, 180, 270] {
            state.angle = .degrees(degrees)
            let center = state.localToOverlay(CGPoint(x: state.lengthPoints / 2, y: mid))
            #expect(abs(center.x - 100) < 0.0001)
            #expect(abs(center.y - 100) < 0.0001)
        }

        // Rotated 90° clockwise, the zero end points up and the far end points down.
        state.angle = .degrees(90)
        let zeroEnd = state.localToOverlay(CGPoint(x: 0, y: mid))
        let farEnd = state.localToOverlay(CGPoint(x: state.lengthPoints, y: mid))
        #expect(abs(zeroEnd.x - 100) < 0.0001 && abs(zeroEnd.y - 50) < 0.0001)
        #expect(abs(farEnd.x - 100) < 0.0001 && abs(farEnd.y - 150) < 0.0001)
    }

    @Test("Length updates clamp to the allowed range")
    func lengthClamping() {
        let state = makeState()
        state.updateLength(points: 1, within: bounds)
        #expect(state.lengthMillimeters == RulerState.minLengthMM)
        // Capped by the screen: a horizontal ruler can be at most one screen-width long.
        state.updateLength(points: 100_000, within: bounds)
        #expect(abs(state.lengthPoints - bounds.width) < 0.001)
        state.updateLength(points: 500, within: bounds)
        #expect(abs(state.lengthMillimeters - 100) < 0.001)
    }

    @Test("Changing length keeps the ruler's center in place")
    func lengthKeepsCenter() {
        let state = makeState()
        state.origin = CGPoint(x: 700, y: 450)
        state.updateLength(points: 900, within: bounds)
        #expect(state.origin == CGPoint(x: 700, y: 450))
        state.updateLength(points: 300, within: bounds)
        #expect(state.origin == CGPoint(x: 700, y: 450))
    }

    @Test("Reset centers the ruler horizontally at 0°")
    func reset() {
        let state = makeState()
        state.angle = .degrees(45)
        state.resetPosition(for: bounds)
        #expect(state.angle.degrees == 0)
        #expect(!state.isSnappedToGuide)
        #expect(abs(state.origin.x - bounds.width / 2) < 1)
        assertInsideBounds(state)
    }

    // MARK: - Clamping

    @Test("Dragging far off-screen is pulled back inside")
    func clampOffScreen() {
        let state = makeState()
        for origin in [CGPoint(x: -500, y: -500), CGPoint(x: 5000, y: 5000), CGPoint(x: -10, y: 4000)] {
            state.origin = origin
            state.clampOrigin(within: bounds)
            assertInsideBounds(state)
        }
    }

    @Test("A rotated ruler is clamped using its rotated corners")
    func clampRotated() {
        let state = makeState()
        state.lengthMillimeters = 100
        for degrees in [0.0, 45, 90, 135, 180, 270] {
            state.angle = .degrees(degrees)
            state.origin = CGPoint(x: -300, y: 1200)
            state.clampOrigin(within: bounds)
            assertInsideBounds(state)
        }
    }

    @Test("Horizontal ruler can sit flush against the top edge")
    func flushTop() {
        let state = makeState()
        state.origin = CGPoint(x: 700, y: -200)
        state.clampOrigin(within: bounds)
        #expect(abs(extent(of: state).minY) < 0.0001)
    }

    @Test("Ruler rotated 90° can sit flush against the left and right edges")
    func flushSides() {
        let state = makeState()
        state.angle = .degrees(90)

        state.origin = CGPoint(x: -500, y: 450)
        state.clampOrigin(within: bounds)
        #expect(abs(extent(of: state).minX) < 0.0001)

        state.origin = CGPoint(x: 5000, y: 450)
        state.clampOrigin(within: bounds)
        #expect(abs(extent(of: state).maxX - bounds.width) < 0.0001)
    }

    @Test("A long ruler is shortened to fit when rotated to vertical")
    func rotationShortensToFit() {
        let state = makeState()
        state.updateLength(points: 100_000, within: bounds)
        state.angle = .degrees(90)
        state.constrainToBounds(bounds)
        #expect(state.lengthPoints <= bounds.height + 0.001)
        assertInsideBounds(state)
    }

    @Test("At any angle, position and length the ruler fits on screen")
    func sweepFits() {
        let state = makeState()
        let origins: [CGPoint] = [
            CGPoint(x: -5000, y: -5000), CGPoint(x: 5000, y: -5000),
            CGPoint(x: -5000, y: 5000), CGPoint(x: 5000, y: 5000),
            CGPoint(x: 700, y: 450), CGPoint(x: -5000, y: 450), CGPoint(x: 5000, y: 450),
            CGPoint(x: 700, y: -5000), CGPoint(x: 700, y: 5000)
        ]
        for degrees in stride(from: 0.0, to: 360.0, by: 15.0) {
            for lengthMM in [50.0, 150.0, 300.0, 500.0] {
                for origin in origins {
                    state.angle = .degrees(degrees)
                    state.lengthMillimeters = lengthMM
                    state.origin = origin
                    state.constrainToBounds(bounds)
                    assertInsideBounds(state)
                }
            }
        }
    }

    // MARK: - Step adjustments (VoiceOver)

    @Test("Angle steps move in 15° increments in both directions")
    func angleSteps() {
        let state = makeState()
        state.stepAngle(byDegrees: 15, within: bounds)
        #expect(abs(state.angle.degrees - 15) < 0.0001)
        state.stepAngle(byDegrees: 15, within: bounds)
        #expect(abs(state.angle.degrees - 30) < 0.0001)
        state.stepAngle(byDegrees: -45, within: bounds)
        #expect(abs(AngleSnapper.displayDegrees(for: state.angle) - (-15)) < 0.0001)
    }

    @Test("Length steps add and remove millimeters, within limits")
    func lengthSteps() {
        let state = makeState()
        state.lengthMillimeters = 100
        state.stepLength(byMillimeters: 10, within: bounds)
        #expect(abs(state.lengthMillimeters - 110) < 0.0001)
        state.stepLength(byMillimeters: -200, within: bounds)
        #expect(state.lengthMillimeters == RulerState.minLengthMM)
        state.stepLength(byMillimeters: 10_000, within: bounds)
        #expect(abs(state.lengthPoints - bounds.width) < 0.001)
    }

    @Test("Nudging moves the ruler but keeps it on screen")
    func nudging() {
        let state = makeState()
        state.origin = CGPoint(x: 700, y: 450)
        state.nudge(dx: 20, dy: -20, within: bounds)
        #expect(state.origin == CGPoint(x: 720, y: 430))
        state.nudge(dx: 0, dy: -10_000, within: bounds)
        #expect(abs(extent(of: state).minY) < 0.0001)
    }

    @Test("The accessibility description speaks length and rotation")
    func accessibilityDescription() {
        let state = makeState()
        state.lengthMillimeters = 150
        #expect(state.accessibilityDescription == "15.0 cm long, rotated 0 degrees")
        state.angle = .degrees(270)
        #expect(state.accessibilityDescription == "15.0 cm long, rotated -90 degrees")
    }

    // MARK: - Click-through

    @Test("Only the ruler and the banner capture the mouse")
    func interactiveRegions() {
        let state = makeState()
        state.resetPosition(for: bounds)
        #expect(state.isInteractive(at: state.origin, in: bounds))
        #expect(state.isInteractive(at: CGPoint(x: state.origin.x + 40, y: state.origin.y + 20), in: bounds))

        // Away from the ruler (and below the banner area): clicks must pass through.
        #expect(!state.isInteractive(at: CGPoint(x: 100, y: bounds.height - 40), in: bounds))
        #expect(!state.isInteractive(at: CGPoint(x: state.origin.x, y: state.origin.y + RulerState.rulerThicknessPoints + 80), in: bounds))
    }

    @Test("Hit testing follows a rotated ruler")
    func interactiveRegionsRotated() {
        let state = makeState()
        state.origin = CGPoint(x: 600, y: 300)
        state.angle = .degrees(90)
        state.lengthMillimeters = 100   // 500 pt, so the body spans y 50...550 and x 566...634
        #expect(state.isInteractive(at: CGPoint(x: 610, y: 500), in: bounds))
        #expect(!state.isInteractive(at: CGPoint(x: 680, y: 500), in: bounds))
        #expect(!state.isInteractive(at: CGPoint(x: 600, y: 600), in: bounds))
    }

    // MARK: - Settings

    @Test("Opacity level maps 0...10 onto 0.0...1.0")
    func opacityMapping() {
        let state = makeState()
        #expect(state.opacityLevel == RulerState.defaultOpacityLevel)
        state.opacityLevel = 0
        #expect(state.bodyOpacity == 0)
        state.opacityLevel = 5
        #expect(abs(state.bodyOpacity - 0.5) < 0.0001)
        state.opacityLevel = 10
        #expect(state.bodyOpacity == 1)
    }

    @Test("Opacity level is clamped to 0...10")
    func opacityClamping() {
        let state = makeState()
        state.opacityLevel = 42
        #expect(state.opacityLevel == 10)
        state.opacityLevel = -3
        #expect(state.opacityLevel == 0)
    }

    @Test("Switching the marked edge does not move the ruler")
    func tickEdgeDoesNotMoveRuler() {
        let state = makeState()
        state.origin = CGPoint(x: 400, y: 300)
        state.angle = .degrees(30)
        let before = corners(of: state)
        state.tickEdge = .bottom
        let after = corners(of: state)
        for (a, b) in zip(before, after) {
            #expect(abs(a.x - b.x) < 0.0001 && abs(a.y - b.y) < 0.0001)
        }
    }
}

struct RulerGesturesTests {
    @Test("Pointer angle is clockwise in y-down coordinates")
    func pointerAngle() {
        let origin = CGPoint.zero
        #expect(abs(RulerGestures.angleRadians(from: origin, to: CGPoint(x: 0, y: 10)) - .pi / 2) < 0.0001)
        #expect(abs(RulerGestures.angleRadians(from: origin, to: CGPoint(x: 10, y: 0))) < 0.0001)
    }

    @Test("Drag distance along the ruler axis")
    func translationAlongAxis() {
        let drag = CGSize(width: 30, height: 40)
        #expect(abs(RulerGestures.translationAlongAxis(drag, angle: .zero) - 30) < 0.0001)
        #expect(abs(RulerGestures.translationAlongAxis(drag, angle: .degrees(90)) - 40) < 0.0001)
        #expect(abs(RulerGestures.translationAlongAxis(drag, angle: .degrees(180)) + 30) < 0.0001)
    }
}

@MainActor
struct RulerViewTests {
    @Test("The pinch symbol exists on this system")
    func pinchSymbol() {
        #expect(RulerView.pinchSymbolName == "hand.pinch")
        #expect(NSImage(systemSymbolName: RulerView.pinchSymbolName, accessibilityDescription: nil) != nil)
    }
}
