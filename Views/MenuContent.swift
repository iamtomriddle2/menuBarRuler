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
