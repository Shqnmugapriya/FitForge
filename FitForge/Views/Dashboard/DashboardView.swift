import SwiftData
import SwiftUI

/// Compact V1.2 Royal Titanium Dashboard providing an immediate fitness overview.
struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \Workout.workoutDate, order: .reverse) private var workouts: [Workout]

    @StateObject private var viewModel = DashboardViewModel()
    @ObservedObject var settingsViewModel: SettingsViewModel

    let onViewAllWorkouts: () -> Void
    let onViewPlannedWorkouts: () -> Void

    private var stats: DashboardStatistics {
        viewModel.computeStatistics(
            from: workouts,
            weeklyGoalTarget: settingsViewModel.weeklyWorkoutGoal
        )
    }

    private var todaysPlanned: [Workout] {
        viewModel.todaysPlannedWorkouts(from: workouts)
    }

    private var recentWorkouts: [Workout] {
        viewModel.recentWorkouts(from: workouts, limit: 2)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    greetingHeader
                    weeklyGoalCard
                    fitnessOverviewStrip
                    todaysWorkoutSection
                    recentActivitySection
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, Theme.Spacing.xs)
                .padding(.bottom, Theme.Spacing.md)
            }
            .contentMargins(.bottom, Theme.Spacing.lg, for: .scrollContent)
            .royalScreenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: Theme.Spacing.sm) {
                        FitForgeEmblemView(size: 22)
                        HStack(spacing: 0) {
                            Text("FIT")
                                .font(.headline.weight(.heavy))
                                .foregroundStyle(Theme.primaryText)
                            Text("FORGE")
                                .font(.headline.weight(.heavy))
                                .foregroundStyle(Theme.metallicGold)
                        }
                        .tracking(1.4)
                    }
                }
            }
        }
    }

    // MARK: - A. Compact Branding & Greeting

    private var greetingHeader: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(DateUtilities.formattedDate(Date()).uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.metallicGold)
                .tracking(0.8)

            Text(DateUtilities.greeting())
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.primaryText)

            Text(DateUtilities.motivationMessage())
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(2)
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    // MARK: - B. Compact Weekly Goal Card

    private var weeklyGoalCard: some View {
        let remainingDays = max(0, stats.weeklyGoalTarget - stats.weeklyActiveDays)
        let goalSummaryText = remainingDays == 0
            ? "Weekly goal achieved!"
            : "\(remainingDays) \(remainingDays == 1 ? "day" : "days") left to reach goal"

        return VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.md) {
                GoalProgressView(
                    completedDays: stats.weeklyActiveDays,
                    goalDays: stats.weeklyGoalTarget,
                    size: 62,
                    lineWidth: 6
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text("Weekly Goal")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.primaryText)

                    Text("\(stats.weeklyActiveDays) of \(stats.weeklyGoalTarget) active days")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.metallicGold)

                    Text(goalSummaryText)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer(minLength: 0)
            }

            Divider()
                .overlay(Theme.titaniumBorderColor)

            HStack(spacing: Theme.Spacing.xs) {
                ForEach(stats.weeklyActivityPoints) { point in
                    let isToday = Calendar.current.isDateInToday(point.date)
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(point.isActive ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.elevatedBackground))
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            isToday
                                                ? Theme.metallicGold
                                                : (point.isActive ? Theme.metallicGold : Theme.titaniumBorderColor),
                                            lineWidth: isToday ? 1.6 : 0.8
                                        )
                                )

                            if point.isActive {
                                Image(systemName: "checkmark")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.primaryBackground)
                            } else if isToday {
                                Circle()
                                    .fill(Theme.metallicGold)
                                    .frame(width: 5, height: 5)
                            }
                        }

                        Text(point.label)
                            .font(.caption2.weight(isToday || point.isActive ? .bold : .regular))
                            .foregroundStyle(isToday || point.isActive ? Theme.metallicGold : Theme.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(point.label)\(isToday ? ", Today" : ""): \(point.completedCount) completed")
                }
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: remainingDays == 0)
    }

    // MARK: - C. Compact Horizontal Fitness Overview

    private var fitnessOverviewStrip: some View {
        let muscleValue = stats.favoriteMuscleGroup?.displayName ?? "—"
        let streakValue = "\(stats.currentStreak) \(stats.currentStreak == 1 ? "day" : "days")"

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    overviewMetric(title: "Completed", value: "\(stats.totalCompletedWorkouts)", symbol: "checkmark.seal.fill", color: Theme.completedStatus)
                    Divider().overlay(Theme.titaniumBorderColor)
                    overviewMetric(title: "Streak", value: streakValue, symbol: "flame.fill", color: Theme.metallicGold)
                    Divider().overlay(Theme.titaniumBorderColor)
                    overviewMetric(title: "Favorite Muscle", value: muscleValue, symbol: stats.favoriteMuscleGroup?.symbolName ?? "figure.strengthtraining.traditional", color: Theme.titaniumSilver)
                }
            } else {
                HStack(spacing: 0) {
                    overviewColumn(
                        title: "Completed",
                        value: "\(stats.totalCompletedWorkouts)",
                        symbol: "checkmark.seal.fill",
                        color: Theme.completedStatus
                    )

                    Divider()
                        .frame(height: 34)
                        .overlay(Theme.titaniumBorderColor)

                    overviewColumn(
                        title: "Streak",
                        value: streakValue,
                        symbol: "flame.fill",
                        color: Theme.metallicGold
                    )

                    Divider()
                        .frame(height: 34)
                        .overlay(Theme.titaniumBorderColor)

                    overviewColumn(
                        title: "Top Muscle",
                        value: muscleValue,
                        symbol: stats.favoriteMuscleGroup?.symbolName ?? "figure.strengthtraining.traditional",
                        color: Theme.titaniumSilver
                    )
                }
            }
        }
        .padding(.vertical, Theme.Spacing.md)
        .padding(.horizontal, Theme.Spacing.sm)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private func overviewColumn(title: String, value: String, symbol: String, color: Color) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
            }

            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }

    private func overviewMetric(title: String, value: String, symbol: String, color: Color) -> some View {
        HStack {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.medium))
                .foregroundStyle(color)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.primaryText)
        }
    }

    // MARK: - D. Today's Workout (Max 2 Planned)

    private var todaysWorkoutSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Today's Workout")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.primaryText)

                Spacer()

                if todaysPlanned.count > 2 {
                    Button("View All", action: onViewPlannedWorkouts)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.metallicGold)
                }
            }

            if todaysPlanned.isEmpty {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.subheadline)
                        .foregroundStyle(Theme.metallicGold)
                    Text("No workouts planned for today.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                }
                .padding(Theme.Spacing.md)
                .royalCard(cornerRadius: Theme.cornerRadiusMedium)
            } else {
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(todaysPlanned.prefix(2)) { workout in
                        NavigationLink {
                            WorkoutDetailView(
                                workout: workout,
                                repository: WorkoutRepository(modelContext: modelContext),
                                weightUnit: settingsViewModel.weightUnit
                            )
                        } label: {
                            WorkoutRowView(
                                workout: workout,
                                weightUnit: settingsViewModel.weightUnit,
                                showChevron: true
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - E. Recent Activity (Max 2 Compact Rows)

    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Recent Activity")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.primaryText)

                Spacer()

                if !workouts.isEmpty {
                    Button("View All", action: onViewAllWorkouts)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.metallicGold)
                }
            }

            if recentWorkouts.isEmpty {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "dumbbell.fill")
                        .font(.subheadline)
                        .foregroundStyle(Theme.titaniumSilver)
                    Text("No workouts recorded yet. Add one in Workouts.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                }
                .padding(Theme.Spacing.md)
                .royalCard(cornerRadius: Theme.cornerRadiusMedium)
            } else {
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(recentWorkouts) { workout in
                        NavigationLink {
                            WorkoutDetailView(
                                workout: workout,
                                repository: WorkoutRepository(modelContext: modelContext),
                                weightUnit: settingsViewModel.weightUnit
                            )
                        } label: {
                            WorkoutRowView(
                                workout: workout,
                                weightUnit: settingsViewModel.weightUnit,
                                isCompact: true,
                                showChevron: true
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
