import SwiftUI

/// Pill badge communicating workout completion status consistently across the app.
struct StatusBadgeView: View {
    let status: WorkoutStatus

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: status.symbolName)
                .font(.caption2.weight(.semibold))
            Text(status.displayName)
                .font(.caption2.weight(.semibold))
        }
        .foregroundStyle(status.color)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            Capsule(style: .continuous)
                .fill(status.color.opacity(0.14))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(status.color.opacity(0.35), lineWidth: 0.8)
        )
        .accessibilityLabel("Status: \(status.displayName)")
    }
}
