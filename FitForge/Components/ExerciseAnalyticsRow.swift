import SwiftUI

/// Compact row displaying grouped exercise analytics and navigation chevron.
struct ExerciseAnalyticsRow: View {
    let summary: ExercisePerformanceSummary
    let weightUnit: WeightDisplayUnit
    var showSecondaryMetric: Bool = false

    private var secondaryMetricText: String {
        if summary.isCardio {
            return NumberFormatting.formatDuration(seconds: summary.totalDurationSeconds)
        }
        if summary.totalVolumeKg > 0 {
            return NumberFormatting.formatVolume(summary.totalVolumeKg, unit: weightUnit)
        }
        if summary.totalDurationSeconds > 0 {
            return NumberFormatting.formatDuration(seconds: summary.totalDurationSeconds)
        }
        return "\(summary.totalSets) sets"
    }

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Theme.latteSurface)
                    .frame(width: 36, height: 36)
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Theme.latteBorder.opacity(0.65), lineWidth: 0.8)
                    .frame(width: 36, height: 36)
                Image(systemName: summary.muscleGroup.symbolName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.lattePrimaryText)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(summary.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.primaryText)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(summary.muscleGroup.displayName)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.interactiveText)

                    if showSecondaryMetric {
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                        Text(secondaryMetricText)
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }

            Spacer(minLength: 4)

            Text("\(summary.timesPerformed)×")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.primaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Theme.elevatedBackground))

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText.opacity(0.75))
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(summary.displayName), \(summary.muscleGroup.displayName), performed \(summary.timesPerformed) \(summary.timesPerformed == 1 ? "time" : "times")\(showSecondaryMetric ? ", \(secondaryMetricText)" : "")"
        )
    }
}
