import Testing
@testable import menuBarRuler

struct DisplayMetricsTests {
    // 14-inch MacBook Pro panel: 3024x1964 at 254 ppi -> 302.4 x 196.4 mm.
    private let panelWidthMM = 3024.0 / 254.0 * 25.4
    private let panelHeightMM = 1964.0 / 254.0 * 25.4
    private let nativeAspect = 3024.0 / 1964.0

    @Test("Default mode: points per mm is points / physical width")
    func defaultMode() {
        let ppm = SystemDisplayMetrics.aspectAwarePointsPerMM(
            modeWidthPoints: 1512, modeHeightPoints: 982,
            modePixelWidth: 3024, modePixelHeight: 1964,
            panelWidthMM: panelWidthMM, panelHeightMM: panelHeightMM,
            nativeAspectRatio: nativeAspect
        )
        #expect(abs(ppm - 5.0) < 0.001)
    }

    @Test("Notch-avoiding mode (wider than native) still spans the full panel width")
    func notchAvoidingMode() {
        let ppm = SystemDisplayMetrics.aspectAwarePointsPerMM(
            modeWidthPoints: 1512, modeHeightPoints: 945,
            modePixelWidth: 3024, modePixelHeight: 1890,
            panelWidthMM: panelWidthMM, panelHeightMM: panelHeightMM,
            nativeAspectRatio: nativeAspect
        )
        #expect(abs(ppm - 5.0) < 0.001)
    }

    @Test("Pillarboxed mode (narrower than native) uses the physical height")
    func pillarboxedMode() {
        let ppm = SystemDisplayMetrics.aspectAwarePointsPerMM(
            modeWidthPoints: 1280, modeHeightPoints: 1024,
            modePixelWidth: 2560, modePixelHeight: 2048,
            panelWidthMM: panelWidthMM, panelHeightMM: panelHeightMM,
            nativeAspectRatio: nativeAspect
        )
        #expect(abs(ppm - 1024.0 / panelHeightMM) < 0.0001)
    }

    @Test("Scaled mode with near-identical aspect ratio gives nearly the same scale")
    func scaledModeRounding() {
        let ppm = SystemDisplayMetrics.aspectAwarePointsPerMM(
            modeWidthPoints: 1800, modeHeightPoints: 1169,
            modePixelWidth: 3600, modePixelHeight: 2338,
            panelWidthMM: panelWidthMM, panelHeightMM: panelHeightMM,
            nativeAspectRatio: nativeAspect
        )
        #expect(abs(ppm - 1800.0 / panelWidthMM) < 0.01)
    }
}

struct MacModelSpecsTests {
    @Test("16-inch MacBook Pro physical size from published specs")
    func sixteenInchSize() throws {
        let spec = try #require(MacModelSpecs.spec(for: "Mac15,7"))
        #expect(abs(spec.physicalWidthMM - 345.6) < 0.1)
        #expect(abs(spec.physicalHeightMM - 223.4) < 0.1)
    }

    @Test("Notch flag matches known models")
    func notchFlags() throws {
        #expect(try #require(MacModelSpecs.spec(for: "Mac14,2")).hasNotch)
        #expect(try !#require(MacModelSpecs.spec(for: "MacBookAir10,1")).hasNotch)
    }

    @Test("Unknown identifiers return nil")
    func unknownModel() {
        #expect(MacModelSpecs.spec(for: "NotAMac1,1") == nil)
    }

    @Test("Every table entry has sane panel dimensions")
    func tableSanity() {
        for (identifier, spec) in MacModelSpecs.table {
            #expect(spec.ppi > 100 && spec.ppi < 400, "\(identifier) ppi")
            #expect(spec.nativeAspectRatio > 1.3 && spec.nativeAspectRatio < 1.9, "\(identifier) aspect")
            #expect(spec.physicalWidthMM > 250 && spec.physicalWidthMM < 600, "\(identifier) width")
        }
    }

    @Test("Running Mac reports a model identifier")
    func currentModel() {
        #expect(MacModelSpecs.currentModelIdentifier()?.isEmpty == false)
    }
}
