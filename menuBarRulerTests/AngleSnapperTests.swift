import SwiftUI
import Testing
@testable import menuBarRuler

struct AngleSnapperTests {
    private func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }

    @Test("Angles within the magnetic threshold snap to the nearest guide",
          arguments: [(2.0, 0.0), (44.0, 45.0), (91.5, 90.0), (359.0, 0.0), (178.0, 180.0)])
    func magneticSnap(input: Double, expected: Double) {
        let result = AngleSnapper.snappedAngle(fromRadians: radians(input), forceStepSnap: false)
        #expect(result.didSnap)
        #expect(abs(result.angle.degrees - expected) < 0.0001)
    }

    @Test("Angles outside the threshold are left untouched")
    func freeRotation() {
        let result = AngleSnapper.snappedAngle(fromRadians: radians(20), forceStepSnap: false)
        #expect(!result.didSnap)
        #expect(abs(result.angle.degrees - 20) < 0.0001)
    }

    @Test("Shift forces 15° steps", arguments: [(22.0, 15.0), (23.0, 30.0), (353.0, 0.0), (100.0, 105.0)])
    func shiftSteps(input: Double, expected: Double) {
        let result = AngleSnapper.snappedAngle(fromRadians: radians(input), forceStepSnap: true)
        #expect(result.didSnap)
        #expect(abs(result.angle.degrees - expected) < 0.0001)
    }

    @Test("Negative radians normalize into [0, 360)")
    func negativeNormalization() {
        #expect(abs(AngleSnapper.normalizeDegrees(-90) - 270) < 0.0001)
        #expect(abs(AngleSnapper.normalizeDegrees(720) - 0) < 0.0001)
    }

    @Test("Display degrees use the [-180, 180] range")
    func displayRange() {
        #expect(abs(AngleSnapper.displayDegrees(for: .degrees(270)) - (-90)) < 0.0001)
        #expect(abs(AngleSnapper.displayDegrees(for: .degrees(180)) - 180) < 0.0001)
        #expect(AngleSnapper.displayDegrees(for: .degrees(0.01)) == 0)
    }
}
