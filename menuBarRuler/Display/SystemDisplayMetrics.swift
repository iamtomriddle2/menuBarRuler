import AppKit
import CoreGraphics
import Foundation

/// Computes display metrics using `MacModelSpecs` for built-in displays and
/// falling back to EDID (`CGDisplayScreenSize`) on desktop Macs or unknown models.
struct SystemDisplayMetrics: DisplayMetricsProviding {
    /// Conservative fallback (~110 ppi) used only if EDID returns zero/invalid dimensions.
    private static let emergencyPointsPerMM = 110.0 / 25.4
    private static let aspectEpsilon = 0.001

    func preferredTargetScreen() -> NSScreen? {
        if let builtIn = NSScreen.screens.first(where: { isBuiltInScreen($0) }) {
            return builtIn
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    func metrics(for screen: NSScreen) -> DisplayMetrics {
        guard let displayID = displayID(for: screen) else {
            return DisplayMetrics(
                pointsPerMillimeter: Self.emergencyPointsPerMM,
                isBuiltIn: false,
                visibleFrame: screen.visibleFrame,
                source: .edidFallback(reason: .missingDisplayMode)
            )
        }

        let builtIn = CGDisplayIsBuiltin(displayID) != 0
        let mode = CGDisplayCopyDisplayMode(displayID)

        guard let mode, mode.pixelWidth > 0, mode.pixelHeight > 0, mode.width > 0, mode.height > 0 else {
            return DisplayMetrics(
                pointsPerMillimeter: edidPointsPerMM(for: displayID, fallbackFrame: screen.frame),
                isBuiltIn: builtIn,
                visibleFrame: screen.visibleFrame,
                source: .edidFallback(reason: .missingDisplayMode)
            )
        }

        if builtIn,
           let modelID = MacModelSpecs.currentModelIdentifier(),
           let spec = MacModelSpecs.spec(for: modelID) {
            let ppm = Self.aspectAwarePointsPerMM(
                modeWidthPoints: Double(mode.width),
                modeHeightPoints: Double(mode.height),
                modePixelWidth: Double(mode.pixelWidth),
                modePixelHeight: Double(mode.pixelHeight),
                panelWidthMM: spec.physicalWidthMM,
                panelHeightMM: spec.physicalHeightMM,
                nativeAspectRatio: spec.nativeAspectRatio
            )
            return DisplayMetrics(
                pointsPerMillimeter: ppm,
                isBuiltIn: true,
                visibleFrame: screen.visibleFrame,
                source: .specTable(modelIdentifier: modelID, modelName: spec.modelName)
            )
        }

        let reason: UncalibratedReason
        if !builtIn {
            let hasAnyBuiltIn = NSScreen.screens.contains(where: { isBuiltInScreen($0) })
            reason = hasAnyBuiltIn ? .externalDisplay : .noBuiltInDisplay
        } else {
            reason = .unknownMacModel
        }

        let edidSize = CGDisplayScreenSize(displayID)
        let ppm: Double
        if edidSize.width > 0, edidSize.height > 0 {
            ppm = Self.aspectAwarePointsPerMM(
                modeWidthPoints: Double(mode.width),
                modeHeightPoints: Double(mode.height),
                modePixelWidth: Double(mode.pixelWidth),
                modePixelHeight: Double(mode.pixelHeight),
                panelWidthMM: Double(edidSize.width),
                panelHeightMM: Double(edidSize.height),
                nativeAspectRatio: Double(edidSize.width / edidSize.height)
            )
        } else {
            ppm = Self.emergencyPointsPerMM
        }

        return DisplayMetrics(
            pointsPerMillimeter: ppm,
            isBuiltIn: builtIn,
            visibleFrame: screen.visibleFrame,
            source: .edidFallback(reason: reason)
        )
    }

    /// Computes points per millimeter while correctly handling scaled modes,
    /// notch-avoiding modes, and pillarboxed/letterboxed aspect ratios.
    ///
    /// - When the active mode's aspect ratio is wider than or equal to the panel's
    ///   native aspect ratio (including "Scale to fit below built-in camera"),
    ///   the image spans the full physical width of the panel.
    /// - When narrower (pillarboxed), the image spans the full physical height.
    static func aspectAwarePointsPerMM(
        modeWidthPoints: Double,
        modeHeightPoints: Double,
        modePixelWidth: Double,
        modePixelHeight: Double,
        panelWidthMM: Double,
        panelHeightMM: Double,
        nativeAspectRatio: Double
    ) -> Double {
        let activeAspectRatio = modePixelWidth / modePixelHeight
        if activeAspectRatio >= nativeAspectRatio - aspectEpsilon {
            return modeWidthPoints / panelWidthMM
        } else {
            return modeHeightPoints / panelHeightMM
        }
    }

    private func isBuiltInScreen(_ screen: NSScreen) -> Bool {
        guard let id = displayID(for: screen) else { return false }
        return CGDisplayIsBuiltin(id) != 0
    }

    private func displayID(for screen: NSScreen) -> CGDirectDisplayID? {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        return CGDirectDisplayID(number.uint32Value)
    }

    private func edidPointsPerMM(for displayID: CGDirectDisplayID, fallbackFrame: CGRect) -> Double {
        let edidSize = CGDisplayScreenSize(displayID)
        guard edidSize.width > 0, fallbackFrame.width > 0 else {
            return Self.emergencyPointsPerMM
        }
        return Double(fallbackFrame.width) / Double(edidSize.width)
    }
}
