import Charts
import SwiftData
import SwiftUI

/// Native Swift Charts analytics screen powered by real SwiftData Workout records.
struct FitForgeProgressView: View {
    @Query(sort: \Workout.workoutDate, order: .reverse) private var workouts: [Workout]
    @StateObject private var viewModel = ProgressViewModel()
    @ObservedObject var settingsViewModel: SettingsViewModel

    private var analytics: ProgressAnalytics {
        viewModel.computeAnalytics(
            from: workouts,
            weeklyGoalTarget: settingsViewModel.weeklyWorkoutGoal
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.sectionSpacing) {
                    Picker("Time Range", selection: $viewModel.selectedRange) {
                        ForEach(AnalyticsTimeRange.allCases) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)

                    streaksAndGoalCard

                    if analytics.completedCount == 0 {
                        EmptyStateView(
                            systemImage: "chart.xyaxis.line",
                            title: "No Completed Workouts in \(viewModel.selectedRange.rawValue)",
                            message: "Complete a workout session to unlock frequency, volume, duration, and muscle distribution charts."
                        )
                    } else {
                        summaryCardsRow
                        workoutFrequencyChartCard
                        trainingVolumeChartCard
                        durationTrendChartCard
                        muscleDistributionCard
                    }
                }
                .padding(Theme.screenPadding)
            }
            .royalScreenBackground()
            .navigationTitle("Progress")
        }
    }

    private var streaksAndGoalCard: some View {
        HStack(spacing: 16) {
            GoalProgressView(
                completedDays: analytics.weeklyActiveDays,
                goalDays: analytics.weeklyGoalTarget,
                size: 86,
                lineWidth: 8
            )

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current Streak")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                        Label("\(analytics.currentStreak)d", systemImage: "flame.fill")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(Theme.metallicGold)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Longest Streak")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                        Label("\(analytics.longestStreak)d", systemImage: "trophy.fill")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(Theme.titaniumSilver)
                    }
                }

                Text("Weekly Goal: \(analytics.weeklyActiveDays) of \(analytics.weeklyGoalTarget) active days")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(Theme.cardPadding)
        .royalCard(highlighted: true)
    }

    private var summaryCardsRow: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
            spacing: 12
        ) {
            StatCardView(
                title: "Completed (\(viewModel.selectedRange.rawValue))",
                value: "\(analytics.completedCount)",
                systemImage: "checkmark.circle.fill",
                accentColor: Theme.completedStatus
            )

            StatCardView(
                title: "Volume (\(viewModel.selectedRange.rawValue))",
                value: NumberFormatting.formatVolume(analytics.totalVolumeKg, unit: settingsViewModel.weightUnit),
                systemImage: "scalemass.fill",
                accentColor: Theme.metallicGold
            )
        }
    }

    private var workoutFrequencyChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(frequencyChartTitle)
                .font(.headline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            Chart(analytics.frequencyPoints) { point in
                BarMark(
                    x: .value("Period", point.label),
                    y: .value("Workouts", point.completedCount)
                )
                .foregroundStyle(Theme.goldGradient)
                .cornerRadius(6)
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
            .frame(height: 190)
        }
        .padding(Theme.cardPadding)
        .royalCard()
    }

    private var trainingVolumeChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Training Volume Trend (\(settingsViewModel.weightUnit.shortLabel))")
                .font(.headline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            Chart(analytics.frequencyPoints) { point in
                let convertedVolume = settingsViewModel.weightUnit.converted(fromKilograms: point.totalVolumeKg)
                AreaMark(
                    x: .value("Period", point.label),
                    y: .value("Volume", convertedVolume)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.metallicGold.opacity(0.35), Theme.metallicGold.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Period", point.label),
                    y: .value("Volume", convertedVolume)
                )
                .foregroundStyle(Theme.metallicGold)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .symbol(Circle().strokeBorder(lineWidth: 2))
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
            .frame(height: 190)
        }
        .padding(Theme.cardPadding)
        .royalCard()
    }

    private var durationTrendChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Workout Duration Trend (minutes)")
                .font(.headline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            Chart(analytics.frequencyPoints) { point in
                BarMark(
                    x: .value("Period", point.label),
                    y: .value("Minutes", point.totalDurationMinutes)
                )
                .foregroundStyle(Theme.titaniumSilver.opacity(0.85))
                .cornerRadius(6)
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
            .frame(height: 180)
        }
        .padding(Theme.cardPadding)
        .royalCard()
    }

    private var muscleDistributionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Muscle Group Distribution")
                .font(.headline.weight(.semibold))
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
            .frame(height: 200)

            VStack(spacing: 8) {
                ForEach(analytics.muscleDistribution) { summary in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(summary.muscleGroup.accentColor)
                            .frame(width: 10, height: 10)
                        Text(summary.muscleGroup.displayName)
                            .font(.subheadline)
                            .foregroundStyle(Theme.primaryText)
                        Spacer()
                        Text("\(summary.completedCount) completed")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.metallicGold)
                    }
                }
            }
        }
        .padding(Theme.cardPadding)
        .royalCard()
    }

    private var frequencyChartTitle: String {
        switch viewModel.selectedRange {
        case .week:
            return "Weekly Workout Frequency"
        case .month:
            return "Monthly Workout Frequency"
        case .allTime:
            return "All-Time Monthly Frequency"
        }
    }
}
