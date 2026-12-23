import CoreGraphics

/// Where the rotate and resize handles sit relative to the ruler body.
///
/// Handles normally live past the far end of the ruler. When the ruler is pushed against a
/// screen edge, they relocate to another side so they always stay reachable.
enum HandlePlacement: CaseIterable, Sendable {
    case trailing
    case bottom
    case top
    case leading
    /// Last resort: on top of the ruler body near its far end.
    case inside

    /// Centers of the two handles in ruler-body space (`(0, 0)` is the body's top-left).
    struct Centers: Equatable, Sendable {
        let rotate: CGPoint
        let resize: CGPoint
    }

    func centers(lengthPoints length: CGFloat, thickness: CGFloat) -> Centers {
        let midY = thickness / 2
        switch self {
        case .trailing:
            return Centers(rotate: CGPoint(x: length + 16, y: midY - 15),
                           resize: CGPoint(x: length + 16, y: midY + 15))
        case .leading:
            return Centers(rotate: CGPoint(x: -16, y: midY - 15),
                           resize: CGPoint(x: -16, y: midY + 15))
        case .bottom:
            return Centers(rotate: CGPoint(x: length - 60, y: thickness + 16),
                           resize: CGPoint(x: length - 30, y: thickness + 16))
        case .top:
            return Centers(rotate: CGPoint(x: length - 60, y: -16),
                           resize: CGPoint(x: length - 30, y: -16))
        case .inside:
            return Centers(rotate: CGPoint(x: length - 46, y: midY),
                           resize: CGPoint(x: length - 16, y: midY))
        }
    }
}
