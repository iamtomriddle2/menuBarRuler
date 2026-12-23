import AppKit
import CoreGraphics
import Foundation

/// Explains why measurements are not backed by the built-in display spec table.
enum UncalibratedReason: String, Equatable, Sendable {
    case noBuiltInDisplay
    case externalDisplay
    case unknownMacModel
    case missingDisplayMode

    var message: String {
        switch self {
        case .noBuiltInDisplay:
            "No built-in display detected (desktop Mac or clamshell mode). Using approximate EDID size."
        case .externalDisplay:
            "External displays are uncalibrated. Using approximate EDID size."
        case .unknownMacModel:
            "Unrecognized Mac model identifier. Using approximate EDID size."
        case .missingDisplayMode:
            "Could not read the active display mode. Measurements may be inaccurate."
        }
    }
}

/// Identifies where a screen's physical scale factor originated.
enum CalibrationSource: Equatable, Sendable {
    case specTable(modelIdentifier: String, modelName: String)
    case edidFallback(reason: UncalibratedReason)
}

/// Computed physical scale and calibration metadata for an `NSScreen`.
struct DisplayMetrics: Equatable, Sendable {
    let pointsPerMillimeter: Double
    let isBuiltIn: Bool
    let visibleFrame: CGRect
    let source: CalibrationSource

    /// `true` only when the screen is a built-in display matched in `MacModelSpecs`.
    var isCalibrated: Bool {
        if case .specTable = source {
            return true
        }
        return false
    }

    var statusSummary: String {
        switch source {
        case let .specTable(_, modelName):
            return "Calibrated · \(modelName)"
        case .edidFallback:
            return "Uncalibrated · Approximate"
        }
    }

    var uncalibratedReason: UncalibratedReason? {
        if case let .edidFallback(reason) = source {
            return reason
        }
        return nil
    }
}

/// Abstraction over system display queries so measurement logic can be unit tested.
protocol DisplayMetricsProviding {
    /// Selects the built-in display when available; otherwise falls back to the main display.
    func preferredTargetScreen() -> NSScreen?

    /// Returns real-world points-per-millimeter and calibration info for the given screen.
    func metrics(for screen: NSScreen) -> DisplayMetrics
}
