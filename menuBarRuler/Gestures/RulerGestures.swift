import AppKit
import SwiftUI

/// Shared gesture coordinate space name and math helpers for moving, resizing,
/// and pivoting the ruler.
enum RulerGestures {
    static let overlayCoordinateSpace = "rulerOverlaySpace"

    /// Projects a pointer location onto the ruler's axis starting at `origin`
    /// to compute the desired ruler length in points.
    static func projectedLengthPoints(
        from origin: CGPoint,
        to pointer: CGPoint,
        angle: Angle
    ) -> CGFloat {
        let dx = pointer.x - origin.x
        let dy = pointer.y - origin.y
        let radians = angle.radians
        let projection = dx * cos(radians) + dy * sin(radians)
        return CGFloat(max(0, projection))
    }

    /// Distance a drag has moved along the ruler's axis (positive toward the far end), used by the
    /// pinch handle to lengthen or shorten the ruler.
    static func translationAlongAxis(_ translation: CGSize, angle: Angle) -> CGFloat {
        let radians = angle.radians
        return translation.width * cos(radians) + translation.height * sin(radians)
    }

    /// Computes the clockwise angle (in radians) from the zero pivot (`origin`)
    /// to the pointer in overlay coordinates.
    static func angleRadians(from origin: CGPoint, to pointer: CGPoint) -> Double {
        atan2(Double(pointer.y - origin.y), Double(pointer.x - origin.x))
    }

    /// Returns `true` when the user is currently holding Shift (used for strict 15° snapping).
    static var isShiftPressed: Bool {
        NSEvent.modifierFlags.contains(.shift)
    }
}

/// Optional trackpad two-finger rotation modifier (macOS 14+) ready to wire in during testing.
struct TrackpadRotateModifier: ViewModifier {
    let onChanged: (Angle) -> Void
    let onEnded: () -> Void

    @State private var lastValue: Angle = .zero

    func body(content: Content) -> some View {
        content.gesture(
            RotateGesture()
                .onChanged { value in
                    let delta = value.rotation - lastValue
                    lastValue = value.rotation
                    onChanged(delta)
                }
                .onEnded { _ in
                    lastValue = .zero
                    onEnded()
                }
        )
    }
}
