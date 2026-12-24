import SwiftUI

/// Warning banner displayed when running on a desktop Mac, in clamshell mode,
/// or on an unrecognized/external display using the approximate EDID fallback.
struct UncalibratedBanner: View {
    let reason: UncalibratedReason
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)

            VStack(alignment: .leading, spacing: 1) {
                Text("Uncalibrated — Approximate Measurements")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(reason.message)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Dismiss for this session")
            .accessibilityLabel("Dismiss warning")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
    }
}
