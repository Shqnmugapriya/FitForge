import SwiftData
import SwiftUI

/// Dedicated Progress & Exercise Analytics screen backed by real SwiftData records.
struct FitForgeProgressView: View {
    @Query(sort: \Workout.workoutDate, order: .reverse) private var workouts: [Workout]
    @StateObject private var viewModel = ProgressViewModel()
    @ObservedObject var settingsViewModel: SettingsViewModel
    var onAddWorkout: (() -> Void)? = nil
    var onViewPlannedWorkouts: (() -> Void)? = nil

    private var analytics: ProgressAnalytics {
        viewModel.computeAnalytics(
            from: workouts,
            weeklyGoalTarget: settingsViewModel.weeklyWorkoutGoal
        )
    }

    private var hasPlannedWorkouts: Bool {
        workouts.contains { $0.status == .planned }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    timeRangeSelector

                    overallSummaryCard

                    if analytics.completedCount == 0 {
                        EmptyStateView(
                            systemImage: "chart.xyaxis.line",
                            title: "No Completed Workouts in \(viewModel.selectedRange.rawValue)",
                            message: hasPlannedWorkouts
                                ? "Mark a planned session complete or log a new workout to unlock insights."
                                : "Complete a workout session to view training insights and exercise performance.",
                            actionTitle: onAddWorkout != nil ? "Log Workout" : nil,
                            action: onAddWorkout,
                            secondaryActionTitle: hasPlannedWorkouts ? "View Planned Workouts" : nil,
                            secondaryAction: hasPlannedWorkouts ? onViewPlannedWorkouts : nil
                        )
                    } else {
                        TrainingInsightsChartView(
                            analytics: analytics,
                            selectedMetric: $viewModel.selectedInsightMetric,
                            weightUnit: settingsViewModel.weightUnit
                        )

                        MuscleDistributionCard(
                            summaries: analytics.muscleDistribution,
                            totalCompleted: analytics.completedCount
                        )

                        exerciseBreakdownPreviewSection
                    }
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, Theme.Spacing.md)
            }
            .contentMargins(.bottom, Theme.Spacing.lg, for: .scrollContent)
            .royalScreenBackground()
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var timeRangeSelector: some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(AnalyticsTimeRange.allCases) { range in
                let isSelected = viewModel.selectedRange == range
                Button {
                    viewModel.selectedRange = range
                } label: {
                    Text(range.rawValue)
                        .font(.caption.weight(isSelected ? .bold : .semibold))
                        .foregroundStyle(isSelected ? Theme.primaryBackground : Theme.titaniumSilver)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall, style: .continuous)
                                .fill(isSelected ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Color.clear))
                        )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium, style: .continuous)
                .fill(Theme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium, style: .continuous)
                .strokeBorder(Theme.titaniumBorderColor, lineWidth: 0.8)
        )
    }

    private var overallSummaryCard: some View {
        VStack(spacing: Theme.Spacing.sm) {
            HStack(spacing: 0) {
                summaryMetricColumn(
                    title: "Completed",
                    value: "\(analytics.completedCount)",
                    color: Theme.completedStatus
                )

                Divider()
                    .frame(height: 28)
                    .overlay(Theme.titaniumBorderColor)

                summaryMetricColumn(
                    title: "Volume",
                    value: NumberFormatting.formatVolume(analytics.totalVolumeKg, unit: settingsViewModel.weightUnit),
                    color: Theme.metallicGold
                )

                Divider()
                    .frame(height: 28)
                    .overlay(Theme.titaniumBorderColor)

                summaryMetricColumn(
                    title: "Duration",
                    value: NumberFormatting.formatDuration(seconds: analytics.totalDurationSeconds),
                    color: Theme.titaniumSilver
                )
            }

            Divider()
                .overlay(Theme.titaniumBorderColor)

            HStack {
                Label("All-Time Streaks:", systemImage: "flame.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)

                Spacer()

                Text("Current \(analytics.currentStreak)d • Longest \(analytics.longestStreak)d")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.metallicGold)
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: analytics.completedCount > 0)
    }

    private func summaryMetricColumn(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.weight(.bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }

    private var exerciseBreakdownPreviewSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Exercise Breakdown")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.primaryText)

                Spacer()

                if !analytics.exerciseSummaries.isEmpty {
                    NavigationLink {
                        ExerciseBreakdownView(
                            range: viewModel.selectedRange,
                            settingsViewModel: settingsViewModel
                        )
                    } label: {
                        Text("View All")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.metallicGold)
                    }
                }
            }

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(analytics.exerciseSummaries.prefix(3)) { summary in
                    NavigationLink {
                        ExerciseProgressDetailView(
                            exerciseKey: summary.key,
                            range: viewModel.selectedRange,
                            settingsViewModel: settingsViewModel
                        )
                    } label: {
                        ExerciseAnalyticsRow(
                            summary: summary,
                            weightUnit: settingsViewModel.weightUnit
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
