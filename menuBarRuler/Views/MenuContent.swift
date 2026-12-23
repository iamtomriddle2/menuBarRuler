import AppKit
import SwiftUI

/// MenuBarExtra dropdown content for controlling the ruler, units, and app lifecycle.
struct MenuContent: View {
    let controller: RulerPanelController
    @Bindable var state: RulerState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Primary show/hide toggle
            Button {
                controller.toggle()
            } label: {
                Label(
                    state.isVisible ? "Hide Ruler" : "Show Ruler",
                    systemImage: state.isVisible ? "eye.slash" : "ruler"
                )
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)

            Button {
                controller.resetRuler()
            } label: {
                Label("Reset Position & Angle", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider()

            // Unit selector
            VStack(alignment: .leading, spacing: 6) {
                Text("Unit")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker("Unit", selection: $state.unit) {
                    ForEach(MeasurementUnit.allCases) { unit in
                        Text(unit.shortName.uppercased()).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            // Which edge carries the markings
            VStack(alignment: .leading, spacing: 6) {
                Text("Markings")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker("Markings", selection: Binding(
                    get: { state.tickEdge },
                    set: { state.setTickEdge($0, within: state.displayMetrics.visibleFrame.size) }
                )) {
                    ForEach(TickEdge.allCases) { edge in
                        Text(edge.displayName).tag(edge)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Divider()

            // Ruler opacity: 0 (transparent) ... 10 (opaque)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Opacity")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(state.opacityLevel)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                Slider(
                    value: Binding(
                        get: { Double(state.opacityLevel) },
                        set: { state.opacityLevel = Int($0.rounded()) }
                    ),
                    in: Double(RulerState.opacityLevelRange.lowerBound)...Double(RulerState.opacityLevelRange.upperBound),
                    step: 1
                ) {
                    Text("Opacity")
                } minimumValueLabel: {
                    Text("0").font(.caption2)
                } maximumValueLabel: {
                    Text("10").font(.caption2)
                }
                .labelsHidden()
            }

            Divider()

            // Calibration status summary
            HStack(spacing: 6) {
                Circle()
                    .fill(state.displayMetrics.isCalibrated ? Color.green : Color.orange)
                    .frame(width: 7, height: 7)

                Text(state.displayMetrics.statusSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Divider()

            Button(role: .destructive) {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit menuBarRuler", systemImage: "power")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .padding(.vertical, 2)
        }
        .padding(12)
        .frame(width: 240)
    }
}
