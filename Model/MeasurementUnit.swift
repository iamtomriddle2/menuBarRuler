import Foundation

/// Visual hierarchy for tick marks drawn along the ruler edge.
enum TickStyle: Equatable, Sendable {
    case major
    case half
    case quarter
    case eighth
    case minor
}

/// Supported real-world measurement units for the ruler.
enum MeasurementUnit: String, CaseIterable, Identifiable, Codable, Sendable {
    case centimeters
    case millimeters
    case inches

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .centimeters: "Centimeters (cm)"
        case .millimeters: "Millimeters (mm)"
        case .inches: "Inches (in)"
        }
    }

    var shortName: String {
        switch self {
        case .centimeters: "cm"
        case .millimeters: "mm"
        case .inches: "in"
        }
    }

    /// Physical length in millimeters represented by one labeled major unit.
    var millimetersPerMajorUnit: Double {
        switch self {
        case .centimeters: 10.0
        case .millimeters: 10.0
        case .inches: 25.4
        }
    }

    /// Number of equal subdivisions inside one major unit interval.
    /// - Centimeters & millimeters: 10 subdivisions (1 mm per tick)
    /// - Inches: 16 subdivisions (1/16" per tick)
    var subdivisionsPerMajorUnit: Int {
        switch self {
        case .centimeters, .millimeters: 10
        case .inches: 16
        }
    }

    /// Label value for a given major unit index (0, 1, 2, ...).
    func labelText(forMajorIndex index: Int) -> String {
        switch self {
        case .centimeters, .inches:
            return "\(index)"
        case .millimeters:
            return "\(index * 10)"
        }
    }

    /// Determines the tick style for a subdivision index within a major unit.
    func tickStyle(forSubdivision index: Int) -> TickStyle {
        if index == 0 {
            return .major
        }

        switch self {
        case .centimeters, .millimeters:
            if index == 5 { return .half }
            return .minor

        case .inches:
            if index == 8 { return .half }
            if index.isMultiple(of: 4) { return .quarter }
            if index.isMultiple(of: 2) { return .eighth }
            return .minor
        }
    }

    /// Formats a physical length in millimeters for the live measurement readout.
    func format(millimeters: Double) -> String {
        switch self {
        case .centimeters:
            return String(format: "%.1f cm", millimeters / 10.0)
        case .millimeters:
            return String(format: "%.0f mm", millimeters.rounded())
        case .inches:
            return Self.formatFractionalInches(millimeters / 25.4)
        }
    }

    /// Formats decimal inches rounded to the nearest 1/16" with a simplified fraction.
    static func formatFractionalInches(_ totalInches: Double) -> String {
        let sixteenths = Int((totalInches * 16.0).rounded())
        let whole = sixteenths / 16
        var numerator = abs(sixteenths % 16)
        var denominator = 16

        if numerator == 0 {
            return "\(whole) in"
        }

        while numerator.isMultiple(of: 2) && denominator > 1 {
            numerator /= 2
            denominator /= 2
        }

        if whole == 0 {
            return "\(numerator)/\(denominator) in"
        }
        return "\(whole) \(numerator)/\(denominator) in"
    }
}
