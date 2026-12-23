import SwiftUI

/// Compact live readout showing the ruler's current physical length and rotation angle.
struct MeasurementReadout: View {
    let lengthMillimeters: Double
    let unit: MeasurementUnit
    let angle: Angle
    let isSnapped: Bool

    var body: some View {
        HStack(spacing: 8) {
            Text(unit.format(millimeters: lengthMillimeters))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.primary)

            Divider()
                .frame(height: 11)

            Text(String(format: "%.0f°", AngleSnapper.displayDegrees(for: angle)))
                .font(.system(size: 11, weight: isSnapped ? .bold : .medium, design: .monospaced))
                .foregroundStyle(isSnapped ? Color.accentColor : .secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(.regularMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(isSnapped ? Color.accentColor.opacity(0.7) : Color.primary.opacity(0.15), lineWidth: 1)
        )
    }
}
