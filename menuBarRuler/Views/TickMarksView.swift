import SwiftUI

/// Canvas-based tick mark and numeric label renderer sized to real-world dimensions.
struct TickMarksView: View {
    let unit: MeasurementUnit
    let pointsPerMillimeter: Double
    let lengthMillimeters: Double

    var body: some View {
        Canvas { context, size in
            let majorUnitMM = unit.millimetersPerMajorUnit
            let subdivisions = unit.subdivisionsPerMajorUnit
            let stepMM = majorUnitMM / Double(subdivisions)
            let totalSubdivisions = Int(floor(lengthMillimeters / stepMM))

            let tickColor = GraphicsContext.Shading.color(.primary.opacity(0.88))
            let subtleTickColor = GraphicsContext.Shading.color(.primary.opacity(0.55))

            for step in 0...totalSubdivisions {
                let mm = Double(step) * stepMM
                let x = CGFloat(mm * pointsPerMillimeter)
                guard x <= size.width + 0.5 else { break }

                let majorIndex = step / subdivisions
                let subIndex = step % subdivisions
                let style = unit.tickStyle(forSubdivision: subIndex)
                let tickHeight = Self.tickHeight(for: style, rulerHeight: size.height)
                let lineWidth: CGFloat = style == .major ? 1.4 : (style == .half ? 1.1 : 0.75)

                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: tickHeight))
                context.stroke(
                    path,
                    with: (style == .major || style == .half) ? tickColor : subtleTickColor,
                    lineWidth: lineWidth
                )

                if style == .major {
                    let label = unit.labelText(forMajorIndex: majorIndex)
                    let text = Text(label)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.primary.opacity(0.9))

                    // Avoid clipping the "0" label against the left edge.
                    let anchor: UnitPoint = majorIndex == 0 ? .topLeading : .top
                    let labelX: CGFloat = majorIndex == 0 ? max(4, x + 2) : x
                    context.draw(
                        text,
                        at: CGPoint(x: labelX, y: tickHeight + 2),
                        anchor: anchor
                    )
                }
            }
        }
    }

    private static func tickHeight(for style: TickStyle, rulerHeight: CGFloat) -> CGFloat {
        switch style {
        case .major: min(24, rulerHeight * 0.36)
        case .half: min(17, rulerHeight * 0.25)
        case .quarter: min(13, rulerHeight * 0.19)
        case .eighth: min(10, rulerHeight * 0.15)
        case .minor: min(7, rulerHeight * 0.10)
        }
    }
}
