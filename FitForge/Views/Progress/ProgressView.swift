import Charts
import SwiftData
import SwiftUI

/// Dedicated detailed fitness analytics screen powered by native Swift Charts and real SwiftData records.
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
                    Picker("Time Range", selection: $viewModel.selectedRange) {
                        ForEach(AnalyticsTimeRange.allCases) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)

                    if analytics.completedCount == 0 {
                        compactStreaksBanner

                        EmptyStateView(
                            systemImage: "chart.xyaxis.line",
                            title: "No Completed Workouts in \(viewModel.selectedRange.rawValue)",
                            message: hasPlannedWorkouts
                                ? "Mark a planned session complete or log a new workout to generate analytics."
                                : "Complete a workout session to view activity, volume, duration, and muscle analytics.",
                            actionTitle: onAddWorkout != nil ? "Log Workout" : nil,
                            action: onAddWorkout,
                            secondaryActionTitle: hasPlannedWorkouts ? "View Planned Workouts" : nil,
                            secondaryAction: hasPlannedWorkouts ? onViewPlannedWorkouts : nil
                        )
                    } else {
                        compactSummaryMetricsCard
                        workoutFrequencyChartCard
                        trainingVolumeChartCard
                        durationTrendChartCard
                        muscleDistributionCard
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

    private var compactStreaksBanner: some View {
        HStack {
            Label("Current Streak: \(analytics.currentStreak)d", systemImage: "flame.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.metallicGold)
            Spacer()
            Label("Longest: \(analytics.longestStreak)d", systemImage: "trophy.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.titaniumSilver)
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var compactSummaryMetricsCard: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(spacing: 0) {
                summaryMetricColumn(
                    title: "Completed",
                    value: "\(analytics.completedCount)",
                    color: Theme.completedStatus
                )

                Divider()
                    .frame(height: 30)
                    .overlay(Theme.titaniumBorderColor)

                summaryMetricColumn(
                    title: "Volume",
                    value: NumberFormatting.formatVolume(analytics.totalVolumeKg, unit: settingsViewModel.weightUnit),
                    color: Theme.metallicGold
                )

                Divider()
                    .frame(height: 30)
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
                Label("Current Streak: \(analytics.currentStreak)d", systemImage: "flame.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.metallicGold)

                Spacer()

                Label("Longest Streak: \(analytics.longestStreak)d", systemImage: "trophy.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.titaniumSilver)
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: true)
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

    private var workoutFrequencyChartCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(frequencyChartTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            Chart(analytics.frequencyPoints) { point in
                BarMark(
                    x: .value("Period", point.label),
                    y: .value("Workouts", point.completedCount)
                )
                .foregroundStyle(Theme.goldGradient)
                .cornerRadius(5)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Theme.titaniumBorderColor)
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .frame(height: 155)
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var trainingVolumeChartCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Training Volume (\(settingsViewModel.weightUnit.shortLabel))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            Chart(analytics.frequencyPoints) { point in
                let convertedVolume = settingsViewModel.weightUnit.converted(fromKilograms: point.totalVolumeKg)
                AreaMark(
                    x: .value("Period", point.label),
                    y: .value("Volume", convertedVolume)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.metallicGold.opacity(0.30), Theme.metallicGold.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Period", point.label),
                    y: .value("Volume", convertedVolume)
                )
                .foregroundStyle(Theme.metallicGold)
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))

                PointMark(
                    x: .value("Period", point.label),
                    y: .value("Volume", convertedVolume)
                )
                .foregroundStyle(Theme.metallicGold)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Theme.titaniumBorderColor)
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .frame(height: 155)
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var durationTrendChartCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Workout Duration (min)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            Chart(analytics.frequencyPoints) { point in
                BarMark(
                    x: .value("Period", point.label),
                    y: .value("Minutes", point.totalDurationMinutes)
                )
                .foregroundStyle(Theme.titaniumSilver.opacity(0.85))
                .cornerRadius(5)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Theme.titaniumBorderColor)
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .frame(height: 150)
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var muscleDistributionCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Muscle Group Distribution")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            Chart(analytics.muscleDistribution) { summary in
                SectorMark(
                    angle: .value("Workouts", summary.completedCount),
                    innerRadius: .ratio(0.56),
                    angularInset: 2
                )
                .foregroundStyle(summary.muscleGroup.accentColor)
                .cornerRadius(4)
            }
            .frame(height: 165)

            VStack(spacing: Theme.Spacing.xs) {
                ForEach(analytics.muscleDistribution) { summary in
                    HStack(spacing: Theme.Spacing.sm) {
                        Circle()
                            .fill(summary.muscleGroup.accentColor)
                            .frame(width: 9, height: 9)
                        Text(summary.muscleGroup.displayName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Theme.primaryText)
                        Spacer()
                        Text("\(summary.completedCount) completed")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.metallicGold)
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var frequencyChartTitle: String {
        switch viewModel.selectedRange {
        case .week:
            return "Weekly Workout Activity"
        case .month:
            return "Monthly Workout Activity"
        case .allTime:
            return "All-Time Monthly Activity"
        }
    }
}
