import AppKit
import SwiftUI

/// Interactive on-screen ruler body combining tick marks, zero-pivot anchor,
/// live readout, resize end handle, and rotation grab handle.
///
/// The view's frame is anchored at `.topLeading` so local `(0, 0)` (the exact zero
/// tick along the top measuring edge) always stays pinned at `state.origin` during
/// resizing and rotation.
struct RulerView: View {
    @Bindable var state: RulerState
    let overlaySize: CGSize

    @State private var dragStartOrigin: CGPoint?

    /// Difference between the ruler's angle and the pointer's angle when a rotation drag
    /// began, so grabbing the handle off-axis doesn't make the ruler jump.
    @State private var rotationGrabOffset: Double?

    /// Handle placement frozen for the duration of a drag so handles never hop under the cursor.
    @State private var lockedPlacement: HandlePlacement?

    /// Ruler pivot captured when a drag starts. Rotate and resize measure the pointer against
    /// this fixed point, so edge clamping can't feed back into the gesture and make it jitter.
    @State private var gesturePivot: CGPoint?

    /// Difference between the ruler's length and the pointer's projected length when a
    /// resize drag began, so grabbing the handle past the end doesn't make the ruler jump.
    @State private var resizeGrabOffset: CGFloat?

    var body: some View {
        let width = state.lengthPoints
        let height = RulerState.rulerThicknessPoints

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

            // Crisp measuring edge highlight along the marked edge
            Rectangle()
                .fill(Color.accentColor.opacity(0.85))
                .frame(height: 1.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: state.tickEdge == .top ? .top : .bottom)

            // Real-world scaled ticks & major labels
            TickMarksView(
                unit: state.unit,
                edge: state.tickEdge,
                pointsPerMillimeter: state.pointsPerMillimeter,
                lengthMillimeters: state.lengthMillimeters
            )
            .clipped()

            // Live length and angle readout tucked inside the lower half of the ruler
            MeasurementReadout(
                lengthMillimeters: state.lengthMillimeters,
                unit: state.unit,
                angle: state.angle,
                isSnapped: state.isSnappedToGuide
            )
            .padding(.leading, 10)
            .padding(state.tickEdge == .top ? .bottom : .top, 6)
            // Keep the readout on the side opposite the markings.
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: state.tickEdge == .top ? .bottomLeading : .topLeading)

            // Zero-end pivot indicator dot
            Circle()
                .fill(Color.accentColor)
                .frame(width: 7, height: 7)
                .overlay(Circle().strokeBorder(.white, lineWidth: 1))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: state.tickEdge == .top ? .topLeading : .bottomLeading)
                .offset(x: -3.5, y: state.tickEdge == .top ? -3.5 : 3.5)
                .allowsHitTesting(false)
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .shadow(color: .black.opacity(0.22), radius: 8, y: 4)
        // Body drag moves the entire ruler while clamping to the target screen.
        .draggableInOverlay(
            onChanged: { value in
                beginInteractionIfNeeded()
                if dragStartOrigin == nil {
                    dragStartOrigin = state.origin
                }
                guard let start = dragStartOrigin else { return }
                state.origin = CGPoint(
                    x: start.x + value.translation.width,
                    y: start.y + value.translation.height
                )
                state.clampOrigin(within: overlaySize)
            },
            onEnded: { _ in
                dragStartOrigin = nil
                endInteraction()
                state.clampOrigin(within: overlaySize)
            }
        )
        // Handles sit in an overlay so the layout frame remains strictly `(width, height)`.
        // They normally sit past the far end, but move to whichever side of the ruler is
        // still on-screen when the ruler is pushed against an edge.
        .overlay(alignment: .topLeading) {
            handlesOverlay
        }
        .rotationEffect(state.angle, anchor: state.tickEdge == .top ? .topLeading : .bottomLeading)
        .offset(x: state.origin.x, y: state.origin.y - state.pivotLocalY)
    }

    private func beginInteractionIfNeeded() {
        if lockedPlacement == nil {
            lockedPlacement = state.handlePlacement(in: overlaySize)
        }
        if gesturePivot == nil {
            gesturePivot = state.origin
        }
    }

    private func endInteraction() {
        lockedPlacement = nil
        gesturePivot = nil
    }

    /// Rotation and resize handles, positioned by `HandlePlacement`.
    private var handlesOverlay: some View {
        let placement = lockedPlacement ?? state.handlePlacement(in: overlaySize)
        let centers = placement.centers(
            lengthPoints: state.lengthPoints,
            thickness: RulerState.rulerThicknessPoints
        )
        let half = RulerState.handleDiameterPoints / 2

        return ZStack(alignment: .topLeading) {
            rotateHandle
                .offset(x: centers.rotate.x - half, y: centers.rotate.y - half)
            resizeHandle
                .offset(x: centers.resize.x - half, y: centers.resize.y - half)
        }
    }

    /// Rotation grab handle: pivots around the zero end.
    private var rotateHandle: some View {
        handleButton(
            systemImage: "arrow.triangle.2.circlepath",
            helpText: "Drag to rotate around zero end (hold Shift for 15° steps)"
        )
        .draggableInOverlay(
            onChanged: { value in
                beginInteractionIfNeeded()
                let pivot = gesturePivot ?? state.origin
                let pointerRadians = RulerGestures.angleRadians(from: pivot, to: value.location)
                if rotationGrabOffset == nil {
                    rotationGrabOffset = state.angle.radians - pointerRadians
                }
                state.updateAngle(
                    radians: pointerRadians + (rotationGrabOffset ?? 0),
                    forceStepSnap: RulerGestures.isShiftPressed
                )
                state.clampOrigin(within: overlaySize)
            },
            onEnded: { _ in
                rotationGrabOffset = nil
                endInteraction()
                state.clampOrigin(within: overlaySize)
            }
        )
    }

    /// Resize handle: stretches or shrinks the ruler along its current axis.
    private var resizeHandle: some View {
        handleButton(
            systemImage: "arrow.left.and.right",
            helpText: "Drag to resize ruler length"
        )
        .draggableInOverlay(
            onChanged: { value in
                beginInteractionIfNeeded()
                let pivot = gesturePivot ?? state.origin
                let projected = RulerGestures.projectedLengthPoints(
                    from: pivot,
                    to: value.location,
                    angle: state.angle
                )
                if resizeGrabOffset == nil {
                    resizeGrabOffset = state.lengthPoints - projected
                }
                state.updateLength(points: projected + (resizeGrabOffset ?? 0))
                state.clampOrigin(within: overlaySize)
            },
            onEnded: { _ in
                resizeGrabOffset = nil
                endInteraction()
                state.clampOrigin(within: overlaySize)
            }
        )
    }

    private func handleButton(systemImage: String, helpText: String) -> some View {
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
    }
}
