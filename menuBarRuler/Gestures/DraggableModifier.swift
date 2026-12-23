import SwiftUI

/// Reusable left-mouse drag modifier reported in the overlay's named coordinate space.
struct DraggableModifier: ViewModifier {
    let coordinateSpaceName: String
    let onChanged: (DragGesture.Value) -> Void
    let onEnded: (DragGesture.Value) -> Void

    func body(content: Content) -> some View {
        content.gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named(coordinateSpaceName))
                .onChanged(onChanged)
                .onEnded(onEnded)
        )
    }
}

extension View {
    func draggableInOverlay(
        coordinateSpace: String = RulerGestures.overlayCoordinateSpace,
        onChanged: @escaping (DragGesture.Value) -> Void,
        onEnded: @escaping (DragGesture.Value) -> Void = { _ in }
    ) -> some View {
        modifier(
            DraggableModifier(
                coordinateSpaceName: coordinateSpace,
                onChanged: onChanged,
                onEnded: onEnded
            )
        )
    }
}
