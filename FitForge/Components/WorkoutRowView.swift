import SwiftUI

/// Reusable workout summary card used on Dashboard and Workout List screens.
struct WorkoutRowView: View {
    let workout: Workout
    var weightUnit: WeightDisplayUnit = .kilograms

    private var metricsSummary: String {
        if workout.status == .restDay {
            return "Recovery & Rest"
        }
        var parts: [String] = []
        if workout.sets > 0 && workout.repetitions > 0 {
            parts.append("\(workout.sets) × \(workout.repetitions)")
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
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(workout.muscleGroup.accentColor.opacity(0.16))
                    .frame(width: 42, height: 42)
                Image(systemName: workout.muscleGroup.symbolName)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(workout.muscleGroup.accentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: Theme.Spacing.sm) {
                    Text(workout.exerciseName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    StatusBadgeView(status: workout.status)
                }

                HStack(spacing: 6) {
                    Text(workout.muscleGroup.displayName)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.metallicGold)
                    Text("•")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                    Text(metricsSummary)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(1)
                }

                HStack {
                    Label(DateUtilities.shortFormattedDate(workout.workoutDate), systemImage: "calendar")
                        .font(.caption2)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                    if workout.trainingVolume > 0 {
                        Text("Vol: \(NumberFormatting.formatVolume(workout.trainingVolume, unit: weightUnit))")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(Theme.titaniumSilver)
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(workout.exerciseName), \(workout.muscleGroup.displayName), \(workout.status.displayName), \(metricsSummary), \(DateUtilities.shortFormattedDate(workout.workoutDate))"
        )
    }
}
