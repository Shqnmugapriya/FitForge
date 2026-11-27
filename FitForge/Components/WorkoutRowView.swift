import SwiftUI

/// Reusable compact workout row used on Dashboard and Workout List screens.
struct WorkoutRowView: View {
    let workout: Workout
    var weightUnit: WeightDisplayUnit = .kilograms
    var isCompact: Bool = false
    var showChevron: Bool = false

    private var metricsSummary: String {
        if workout.status == .restDay {
            return "Recovery & Rest"
        }
        var parts: [String] = []
        if workout.sets > 0 && workout.repetitions > 0 {
            parts.append("\(workout.sets)×\(workout.repetitions)")
        }
        if workout.weightKg > 0 {
            parts.append(NumberFormatting.formatWeight(workout.weightKg, unit: weightUnit))
        }
        if workout.durationSeconds > 0 {
            parts.append(NumberFormatting.formatDuration(seconds: workout.durationSeconds))
        }
        return parts.isEmpty ? workout.muscleGroup.displayName : parts.joined(separator: " • ")
    }

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(workout.muscleGroup.accentColor.opacity(0.16))
                    .frame(width: isCompact ? 36 : 40, height: isCompact ? 36 : 40)
                Image(systemName: workout.muscleGroup.symbolName)
                    .font((isCompact ? Font.subheadline : Font.body).weight(.semibold))
                    .foregroundStyle(workout.muscleGroup.accentColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .center, spacing: Theme.Spacing.sm) {
                    Text(workout.exerciseName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    StatusBadgeView(status: workout.status)
                }

                if isCompact {
                    HStack(spacing: 6) {
                        Text(workout.muscleGroup.displayName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Theme.interactiveText)
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                        Text(DateUtilities.shortFormattedDate(workout.workoutDate))
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                } else {
                    HStack(spacing: 6) {
                        Text(workout.muscleGroup.displayName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Theme.interactiveText)
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                        Text(metricsSummary)
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                            .lineLimit(1)
                    }
                }
            }

            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText.opacity(0.75))
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, isCompact ? 10 : 11)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(workout.exerciseName), \(workout.muscleGroup.displayName), \(workout.status.displayName), \(metricsSummary), \(DateUtilities.shortFormattedDate(workout.workoutDate))"
        )
    }
}
