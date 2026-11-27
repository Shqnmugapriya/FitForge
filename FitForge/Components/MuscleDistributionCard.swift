import Charts
import SwiftUI

/// Compact horizontal Muscle Group Distribution card with 100pt donut chart and expandable breakdown.
struct MuscleDistributionCard: View {
    let summaries: [MuscleGroupSummary]
    let totalCompleted: Int

    @State private var isExpanded = false

    private var visibleSummaries: [MuscleGroupSummary] {
        if isExpanded || summaries.count <= 3 {
            return summaries
        }
        return Array(summaries.prefix(3))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Text("Muscle Distribution")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.primaryText)

                Spacer()

                if summaries.count > 3 {
                    Button(isExpanded ? "Show Less" : "Show All (\(summaries.count))") {
                        isExpanded.toggle()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.interactiveText)
                }
            }

            HStack(alignment: .center, spacing: Theme.Spacing.lg) {
                ZStack {
                    Chart(summaries) { summary in
                        SectorMark(
                            angle: .value("Workouts", summary.completedCount),
                            innerRadius: .ratio(0.62),
                            angularInset: 2
                        )
                        .foregroundStyle(summary.muscleGroup.accentColor)
                        .cornerRadius(3)
                    }
                    .frame(width: 98, height: 98)

                    VStack(spacing: 0) {
                        Text("\(summaries.count)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.primaryText)
                        Text(summaries.count == 1 ? "Group" : "Groups")
                            .font(.caption2)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(summaries.count) muscle groups trained")

                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    ForEach(visibleSummaries) { summary in
                        let pct = summary.percentage(of: totalCompleted)
                        HStack(spacing: Theme.Spacing.sm) {
                            Circle()
                                .fill(summary.muscleGroup.accentColor)
                                .frame(width: 8, height: 8)

                            Text(summary.muscleGroup.displayName)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Theme.primaryText)
                                .lineLimit(1)

                            Spacer(minLength: 4)

                            Text("\(summary.completedCount)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.primaryText)

                            Text("(\(Int(pct.rounded()))%)")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Theme.interactiveText)
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }
}
