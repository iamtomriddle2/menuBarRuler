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

    private func assertInsideBounds(_ state: RulerState) {
        let margin = RulerState.screenMarginPoints - 0.001
        let corners = [
            state.localToOverlay(.zero),
            state.localToOverlay(CGPoint(x: state.lengthPoints, y: 0)),
            state.localToOverlay(CGPoint(x: 0, y: RulerState.rulerThicknessPoints)),
            state.localToOverlay(CGPoint(x: state.lengthPoints, y: RulerState.rulerThicknessPoints))
        ]
        for corner in corners {
            #expect(corner.x >= margin && corner.x <= bounds.width - margin)
            #expect(corner.y >= margin && corner.y <= bounds.height - margin)
        }
    }

    @Test("Length in points follows physical length and scale")
    func lengthPoints() {
        let state = makeState()
        state.lengthMillimeters = 100
        #expect(abs(state.lengthPoints - 500) < 0.001)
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

    @Test("Reset centers the ruler horizontally at 0°")
    func reset() {
        let state = makeState()
        state.angle = .degrees(45)
        state.resetPosition(for: bounds)
        #expect(state.angle.degrees == 0)
        #expect(!state.isSnappedToGuide)
        let center = state.origin.x + state.lengthPoints / 2
        #expect(abs(center - bounds.width / 2) < 1)
        assertInsideBounds(state)
    }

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

    @Test("Horizontal ruler can sit flush against the top edge")
    func flushTop() {
        let state = makeState()
        state.origin = CGPoint(x: 300, y: -200)
        state.clampOrigin(within: bounds)
        #expect(abs(state.origin.y) < 0.0001)
    }

    @Test("Ruler rotated 90° can sit flush against the left and right edges")
    func flushSides() {
        let state = makeState()
        state.angle = .degrees(90)

        state.origin = CGPoint(x: -500, y: 200)
        state.clampOrigin(within: bounds)
        let leftCorners = [CGPoint.zero, CGPoint(x: 0, y: RulerState.rulerThicknessPoints)].map(state.localToOverlay)
        #expect(abs((leftCorners.map(\.x).min() ?? -1)) < 0.0001)

        state.origin = CGPoint(x: 5000, y: 200)
        state.clampOrigin(within: bounds)
        let rightCorners = [CGPoint.zero, CGPoint(x: 0, y: RulerState.rulerThicknessPoints)].map(state.localToOverlay)
        #expect(abs((rightCorners.map(\.x).max() ?? -1) - bounds.width) < 0.0001)
    }

    @Test("Switching the marked edge keeps the ruler body in place")
    func tickEdgeSwitchKeepsBody() {
        let state = makeState()
        state.origin = CGPoint(x: 400, y: 300)
        state.angle = .degrees(30)
        let before = state.localToOverlay(.zero)

        state.setTickEdge(.bottom, within: bounds)
        #expect(state.tickEdge == .bottom)
        let after = state.localToOverlay(.zero)
        #expect(abs(before.x - after.x) < 0.0001)
        #expect(abs(before.y - after.y) < 0.0001)

        state.setTickEdge(.top, within: bounds)
        let back = state.localToOverlay(.zero)
        #expect(abs(before.x - back.x) < 0.0001)
        #expect(abs(before.y - back.y) < 0.0001)
    }

    @Test("With bottom markings the zero pivot is the bottom-left corner")
    func bottomPivot() {
        let state = makeState()
        state.setTickEdge(.bottom, within: bounds)
        state.origin = CGPoint(x: 100, y: 200)
        state.angle = .degrees(90)
        // The pivot stays put; the body's top-left corner swings around it.
        let pivot = state.localToOverlay(CGPoint(x: 0, y: RulerState.rulerThicknessPoints))
        #expect(abs(pivot.x - 100) < 0.0001)
        #expect(abs(pivot.y - 200) < 0.0001)
    }

    @Test("Handles stay past the far end when there is room")
    func handlesTrailingByDefault() {
        let state = makeState()
        state.resetPosition(for: bounds)
        #expect(state.handlePlacement(in: bounds) == .trailing)
    }

    @Test("Handles relocate when the ruler is against the right edge")
    func handlesMoveAtRightEdge() {
        let state = makeState()
        state.lengthMillimeters = 100
        state.origin = CGPoint(x: 5000, y: 300)
        state.clampOrigin(within: bounds)
        let placement = state.handlePlacement(in: bounds)
        #expect(placement != .trailing)
        assertHandlesOnScreen(state, placement)
    }

    @Test("Handles relocate when the ruler is in the bottom-right corner")
    func handlesMoveInCorner() {
        let state = makeState()
        state.lengthMillimeters = 100
        state.origin = CGPoint(x: 5000, y: 5000)
        state.clampOrigin(within: bounds)
        let placement = state.handlePlacement(in: bounds)
        #expect(placement == .top)
        assertHandlesOnScreen(state, placement)
    }

    @Test("Handles stay reachable for a vertical ruler against every wall")
    func handlesReachableWhenVertical() {
        let state = makeState()
        state.lengthMillimeters = 100
        state.angle = .degrees(90)
        for origin in [CGPoint(x: -5000, y: 300), CGPoint(x: 5000, y: 300),
                       CGPoint(x: 300, y: -5000), CGPoint(x: 300, y: 5000),
                       CGPoint(x: 5000, y: 5000), CGPoint(x: -5000, y: -5000)] {
            state.origin = origin
            state.clampOrigin(within: bounds)
            assertHandlesOnScreen(state, state.handlePlacement(in: bounds))
        }
    }

    private func assertHandlesOnScreen(_ state: RulerState, _ placement: HandlePlacement) {
        let centers = placement.centers(lengthPoints: state.lengthPoints, thickness: RulerState.rulerThicknessPoints)
        for center in [centers.rotate, centers.resize] {
            let point = state.localToOverlay(center)
            #expect(point.x >= 12 && point.x <= bounds.width - 12)
            #expect(point.y >= 12 && point.y <= bounds.height - 12)
        }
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

    @Test("At any angle, position and length the ruler fits and its handles stay reachable")
    func sweepReachability() {
        let state = makeState()
        let origins: [CGPoint] = [
            CGPoint(x: -5000, y: -5000), CGPoint(x: 5000, y: -5000),
            CGPoint(x: -5000, y: 5000), CGPoint(x: 5000, y: 5000),
            CGPoint(x: 700, y: 450), CGPoint(x: -5000, y: 450), CGPoint(x: 5000, y: 450),
            CGPoint(x: 700, y: -5000), CGPoint(x: 700, y: 5000)
        ]
        for edge in TickEdge.allCases {
            state.setTickEdge(edge, within: bounds)
            for degrees in stride(from: 0.0, to: 360.0, by: 15.0) {
                for lengthMM in [50.0, 150.0, 300.0, 500.0] {
                    for origin in origins {
                        state.angle = .degrees(degrees)
                        state.lengthMillimeters = lengthMM
                        state.origin = origin
                        state.constrainToBounds(bounds)
                        assertInsideBounds(state)
                        assertHandlesOnScreen(state, state.handlePlacement(in: bounds))
                    }
                }
            }
        }
    }

    @Test("Only the ruler, its handles and the banner capture the mouse")
    func interactiveRegions() {
        let state = makeState()
        state.resetPosition(for: bounds)
        let bodyPoint = CGPoint(x: state.origin.x + 40, y: state.origin.y + 30)
        #expect(state.isInteractive(at: bodyPoint, in: bounds))

        let rotate = state.localToOverlay(state.handlePlacement(in: bounds)
            .centers(lengthPoints: state.lengthPoints, thickness: RulerState.rulerThicknessPoints).rotate)
        #expect(state.isInteractive(at: rotate, in: bounds))

        // Well away from the ruler (and below the banner area): clicks must pass through.
        #expect(!state.isInteractive(at: CGPoint(x: 100, y: bounds.height - 40), in: bounds))
        #expect(!state.isInteractive(at: CGPoint(x: bodyPoint.x, y: state.origin.y + RulerState.rulerThicknessPoints + 80), in: bounds))
    }

    @Test("Hit testing follows a rotated ruler")
    func interactiveRegionsRotated() {
        let state = makeState()
        state.origin = CGPoint(x: 600, y: 200)
        state.angle = .degrees(90)
        state.lengthMillimeters = 100
        // Rotated 90° clockwise, the body runs downward and its thickness extends to the left.
        #expect(state.isInteractive(at: CGPoint(x: 580, y: 400), in: bounds))
        #expect(!state.isInteractive(at: CGPoint(x: 680, y: 400), in: bounds))
        #expect(!state.isInteractive(at: CGPoint(x: 400, y: 200 - 5), in: bounds))
    }

    @Test("Rotation pivots around the zero end")
    func pivot() {
        let state = makeState()
        state.origin = CGPoint(x: 100, y: 100)
        state.angle = .degrees(90)
        let end = state.localToOverlay(CGPoint(x: 50, y: 0))
        #expect(abs(end.x - 100) < 0.001)
        #expect(abs(end.y - 150) < 0.001)
    }
}

struct RulerGesturesTests {
    @Test("Pointer projection onto the ruler axis")
    func projection() {
        let origin = CGPoint(x: 10, y: 10)
        #expect(abs(RulerGestures.projectedLengthPoints(from: origin, to: CGPoint(x: 110, y: 10), angle: .zero) - 100) < 0.001)
        #expect(abs(RulerGestures.projectedLengthPoints(from: origin, to: CGPoint(x: 10, y: 60), angle: .degrees(90)) - 50) < 0.001)
        #expect(RulerGestures.projectedLengthPoints(from: origin, to: CGPoint(x: -50, y: 10), angle: .zero) == 0)
    }

    @Test("Pointer angle is clockwise in y-down coordinates")
    func pointerAngle() {
        let origin = CGPoint.zero
        #expect(abs(RulerGestures.angleRadians(from: origin, to: CGPoint(x: 0, y: 10)) - .pi / 2) < 0.0001)
        #expect(abs(RulerGestures.angleRadians(from: origin, to: CGPoint(x: 10, y: 0))) < 0.0001)
    }
}
