import Foundation

/// Which long edge of the ruler carries the measurement markings.
enum TickEdge: String, CaseIterable, Identifiable, Sendable {
    case top
    case bottom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .top: "Top"
        case .bottom: "Bottom"
        }
    }
}
