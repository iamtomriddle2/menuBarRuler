import AppKit
import SwiftUI

/// Interactive on-screen ruler: tick marks, live readout, and a rotate handle and a pinch
/// (lengthen / shorten) handle built into the middle of the ruler.
///
/// The ruler rotates around its center and lengthens or shortens symmetrically about it.
struct RulerView: View {
    @Bindable var state: RulerState
    let overlaySize: CGSize

    /// Pinch symbol for the length handle, falling back to arrows if the symbol is unavailable.
    static let pinchSymbolName: String =
        NSImage(systemSymbolName: "hand.pinch", accessibilityDescription: nil) != nil
        ? "hand.pinch" : "arrow.left.and.right"

    /// Below this length the readout would run into the handles in the middle, so it is hidden.
    private static let minLengthForReadout: CGFloat = 290

    /// Distance (points) moved by each VoiceOver "Move" action.
    private static let nudgePoints: CGFloat = 20

    /// Length change (millimeters) per VoiceOver increment / decrement on the pinch handle.
    private static let lengthStepMillimeters: Double = 10

    @State private var dragStartOrigin: CGPoint?

    /// Difference between the ruler's angle and the pointer's angle when a rotation drag
    /// began, so grabbing the handle off-center doesn't make the ruler jump.
    @State private var rotationGrabOffset: Double?

    /// Ruler length (points) when a pinch drag began.
    @State private var pinchStartLength: CGFloat?

    /// Ruler center captured when a rotation drag starts. The pointer is measured against this
    /// fixed point, so edge clamping can't feed back into the gesture and make it jitter.
    @State private var gesturePivot: CGPoint?

    var body: some View {
        let width = state.lengthPoints
        let height = RulerState.rulerThicknessPoints
        // The handles sit in the half of the ruler that has no markings.
        let handleEdge: Edge = state.tickEdge == .top ? .bottom : .top

        ZStack(alignment: .bottomLeading) {
            // Ruler body; its fill opacity follows the user's 0...10 opacity setting.
            // The outline, ticks, labels and handles stay visible at every level so the
            // ruler remains usable even when the body is fully transparent.
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color(nsColor: .windowBackgroundColor).opacity(state.bodyOpacity))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.28), lineWidth: 1)
                )

            // Real-world scaled ticks & major labels
            TickMarksView(
                unit: state.unit,
                edge: state.tickEdge,
                pointsPerMillimeter: state.pointsPerMillimeter,
                lengthMillimeters: state.lengthMillimeters
            )
            .clipped()
            .accessibilityHidden(true)

            // Live length and angle readout, on the side opposite the markings
            if width >= Self.minLengthForReadout {
                MeasurementReadout(
                    lengthMillimeters: state.lengthMillimeters,
                    unit: state.unit,
                    angle: state.angle,
                    isSnapped: state.isSnappedToGuide
                )
                .padding(.leading, 10)
                .padding(handleEdge == .bottom ? .bottom : .top, 6)
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: handleEdge == .bottom ? .bottomLeading : .topLeading
                )
                .accessibilityHidden(true)   // The ruler's accessibility value already says this.
            }

            // Rotate and pinch handles, embedded in the middle of the ruler
            HStack(spacing: 12) {
                rotateHandle
                pinchHandle
            }
            .padding(handleEdge == .bottom ? .bottom : .top, 4)
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: handleEdge == .bottom ? .bottom : .top
            )
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .shadow(color: .black.opacity(0.22), radius: 8, y: 4)
        // Body drag moves the entire ruler while clamping to the target screen.
        .draggableInOverlay(
            onChanged: { value in
                if dragStartOrigin == nil {
                    dragStartOrigin = state.origin
                }
                guard let start = dragStartOrigin else { return }
                state.origin = CGPoint(
                    x: start.x + value.translation.width,
                    y: start.y + value.translation.height
                )
                state.constrainToBounds(overlaySize)
            },
            onEnded: { _ in
                dragStartOrigin = nil
                state.constrainToBounds(overlaySize)
            }
        )
        .rotationEffect(state.angle, anchor: .center)
        .offset(x: state.origin.x - width / 2, y: state.origin.y - height / 2)
        // VoiceOver: the ruler is one container whose value is its length and rotation. Dragging
        // isn't possible with VoiceOver, so moving is offered as actions.
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ruler")
        .accessibilityValue(state.accessibilityDescription)
        .accessibilityAction(named: "Move Left") { state.nudge(dx: -Self.nudgePoints, dy: 0, within: overlaySize) }
        .accessibilityAction(named: "Move Right") { state.nudge(dx: Self.nudgePoints, dy: 0, within: overlaySize) }
        .accessibilityAction(named: "Move Up") { state.nudge(dx: 0, dy: -Self.nudgePoints, within: overlaySize) }
        .accessibilityAction(named: "Move Down") { state.nudge(dx: 0, dy: Self.nudgePoints, within: overlaySize) }
    }

    /// Rotation handle: pivots the ruler around its center.
    private var rotateHandle: some View {
        handleButton(
            systemImage: "arrow.triangle.2.circlepath",
            helpText: "Drag to rotate around the center (hold Shift for 15° steps)",
            accessibilityLabel: "Rotate ruler",
            accessibilityHint: "Swipe up or down to rotate in 15 degree steps.",
            accessibilityValue: "\(Int(AngleSnapper.displayDegrees(for: state.angle).rounded())) degrees"
        )
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: state.stepAngle(byDegrees: 15, within: overlaySize)
            case .decrement: state.stepAngle(byDegrees: -15, within: overlaySize)
            @unknown default: break
            }
        }
        .draggableInOverlay(
            onChanged: { value in
                if gesturePivot == nil { gesturePivot = state.origin }
                let pivot = gesturePivot ?? state.origin
                let pointerRadians = RulerGestures.angleRadians(from: pivot, to: value.location)
                if rotationGrabOffset == nil {
                    rotationGrabOffset = state.angle.radians - pointerRadians
                }
                state.updateAngle(
                    radians: pointerRadians + (rotationGrabOffset ?? 0),
                    forceStepSnap: RulerGestures.isShiftPressed
                )
                state.constrainToBounds(overlaySize)
            },
            onEnded: { _ in
                rotationGrabOffset = nil
                gesturePivot = nil
                state.constrainToBounds(overlaySize)
            }
        )
    }

    /// Pinch handle: drag along the ruler to lengthen or shorten it about its center.
    private var pinchHandle: some View {
        handleButton(
            systemImage: Self.pinchSymbolName,
            helpText: "Drag along the ruler to extend or shorten it",
            accessibilityLabel: "Ruler length",
            accessibilityHint: "Swipe up to lengthen or down to shorten by 1 centimeter.",
            accessibilityValue: state.unit.format(millimeters: state.lengthMillimeters)
        )
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: state.stepLength(byMillimeters: Self.lengthStepMillimeters, within: overlaySize)
            case .decrement: state.stepLength(byMillimeters: -Self.lengthStepMillimeters, within: overlaySize)
            @unknown default: break
            }
        }
        .draggableInOverlay(
            onChanged: { value in
                if pinchStartLength == nil { pinchStartLength = state.lengthPoints }
                let delta = RulerGestures.translationAlongAxis(value.translation, angle: state.angle)
                // Both ends move, so the length changes by twice the drag distance.
                state.updateLength(
                    points: (pinchStartLength ?? state.lengthPoints) + 2 * delta,
                    within: overlaySize
                )
                state.constrainToBounds(overlaySize)
            },
            onEnded: { _ in
                pinchStartLength = nil
                state.constrainToBounds(overlaySize)
            }
        )
    }

    private func handleButton(
        systemImage: String,
        helpText: String,
        accessibilityLabel: String,
        accessibilityHint: String,
        accessibilityValue: String
    ) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.primary)
            .frame(width: RulerState.handleDiameterPoints, height: RulerState.handleDiameterPoints)
            .background(.regularMaterial, in: Circle())
            .overlay(
                Circle()
                    .strokeBorder(Color.primary.opacity(0.25), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
            .help(helpText)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint(accessibilityHint)
            .accessibilityValue(accessibilityValue)
    }
}
