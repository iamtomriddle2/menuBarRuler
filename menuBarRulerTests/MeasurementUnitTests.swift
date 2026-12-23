import Testing
@testable import menuBarRuler

struct MeasurementUnitTests {
    @Test("Fractional inches reduce to simplest form",
          arguments: [(0.0625, "1/16 in"), (0.75, "3/4 in"), (0.5, "1/2 in"),
                      (1.5, "1 1/2 in"), (2.0, "2 in"), (0.0, "0 in"), (3.3125, "3 5/16 in")])
    func fractionalInches(input: Double, expected: String) {
        #expect(MeasurementUnit.formatFractionalInches(input) == expected)
    }

    @Test("Readout formatting per unit")
    func readoutFormatting() {
        #expect(MeasurementUnit.centimeters.format(millimeters: 100) == "10.0 cm")
        #expect(MeasurementUnit.millimeters.format(millimeters: 12.4) == "12 mm")
        #expect(MeasurementUnit.inches.format(millimeters: 25.4) == "1 in")
    }

    @Test("Metric tick hierarchy: major at 0, half at 5, minor elsewhere")
    func metricTicks() {
        for unit in [MeasurementUnit.centimeters, .millimeters] {
            #expect(unit.tickStyle(forSubdivision: 0) == .major)
            #expect(unit.tickStyle(forSubdivision: 5) == .half)
            #expect(unit.tickStyle(forSubdivision: 3) == .minor)
        }
    }

    @Test("Inch tick hierarchy follows 1/2, 1/4, 1/8, 1/16")
    func inchTicks() {
        let unit = MeasurementUnit.inches
        #expect(unit.tickStyle(forSubdivision: 0) == .major)
        #expect(unit.tickStyle(forSubdivision: 8) == .half)
        #expect(unit.tickStyle(forSubdivision: 4) == .quarter)
        #expect(unit.tickStyle(forSubdivision: 12) == .quarter)
        #expect(unit.tickStyle(forSubdivision: 2) == .eighth)
        #expect(unit.tickStyle(forSubdivision: 1) == .minor)
    }

    @Test("Millimeter labels count in tens")
    func labels() {
        #expect(MeasurementUnit.millimeters.labelText(forMajorIndex: 3) == "30")
        #expect(MeasurementUnit.centimeters.labelText(forMajorIndex: 3) == "3")
        #expect(MeasurementUnit.inches.labelText(forMajorIndex: 3) == "3")
    }
}
