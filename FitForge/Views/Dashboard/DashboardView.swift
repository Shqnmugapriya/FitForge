import SwiftData
import SwiftUI

/// Royal Titanium primary dashboard computing live statistics from SwiftData Workout records.
struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Workout.workoutDate, order: .reverse) private var workouts: [Workout]

    @StateObject private var viewModel = DashboardViewModel()
    @ObservedObject var settingsViewModel: SettingsViewModel
    @ObservedObject var authViewModel: AuthViewModel

    let onAddWorkout: () -> Void
    let onViewAllWorkouts: () -> Void

    @State private var showSecuritySheet = false

    private var stats: DashboardStatistics {
        viewModel.computeStatistics(
            from: workouts,
            weeklyGoalTarget: settingsViewModel.weeklyWorkoutGoal
        )
    }

    private var recentWorkouts: [Workout] {
        viewModel.recentWorkouts(from: workouts, limit: 3)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    greetingAndPrimaryActionSection
                    weeklyGoalAndActivityCard
                    statisticsGrid
                    muscleSummaryCard
                    recentWorkoutsSection
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, Theme.Spacing.md)
            }
            .contentMargins(.bottom, Theme.Spacing.lg, for: .scrollContent)
            .royalScreenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: Theme.Spacing.sm) {
                        FitForgeEmblemView(size: 24)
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

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSecuritySheet = true
                    } label: {
                        Image(systemName: "checkmark.shield.fill")
                            .foregroundStyle(Theme.completedStatus)
                    }
                    .accessibilityLabel("App Lock Enabled. Open Security Settings")
                }
            }
            .sheet(isPresented: $showSecuritySheet) {
                NavigationStack {
                    SecuritySettingsView(authViewModel: authViewModel)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Done") {
                                    showSecuritySheet = false
                                }
                                .foregroundStyle(Theme.metallicGold)
                            }
                        }
                }
                .preferredColorScheme(.dark)
            }
        }
    }

    private var greetingAndPrimaryActionSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack(alignment: .center) {
                    Text(DateUtilities.formattedDate(Date()).uppercased())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.metallicGold)
                        .tracking(0.8)

                    Spacer()

                    Button {
                        showSecuritySheet = true
                    } label: {
                        Label("Secured", systemImage: "checkmark.shield.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.completedStatus)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(Theme.completedStatus.opacity(0.14))
                            )
                    }
                    .buttonStyle(.plain)
                }

                Text(DateUtilities.greeting())
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.primaryText)

                Text(DateUtilities.motivationMessage())
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }

            PrimaryButton(title: "Log New Workout", systemImage: "plus.circle.fill", action: onAddWorkout)
        }
    }

    private var weeklyGoalAndActivityCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.lg) {
                GoalProgressView(
                    completedDays: stats.weeklyActiveDays,
                    goalDays: stats.weeklyGoalTarget,
                    size: 76,
                    lineWidth: 7
                )

                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Weekly Activity")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(Theme.primaryText)

                    Text("\(stats.weeklyActiveDays) of \(stats.weeklyGoalTarget) active days")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.metallicGold)

                    Text(stats.weeklyGoalProgress >= 1.0 ? "Weekly goal achieved!" : "Completed sessions count toward active days.")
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
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(point.isActive ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.elevatedBackground))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            isToday
                                                ? Theme.metallicGold
                                                : (point.isActive ? Theme.metallicGold : Theme.titaniumBorderColor),
                                            lineWidth: isToday ? 1.8 : 0.9
                                        )
                                )

                            if point.isActive {
                                Image(systemName: "checkmark")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.primaryBackground)
                            } else if isToday {
                                Circle()
                                    .fill(Theme.metallicGold)
                                    .frame(width: 6, height: 6)
                            }
                        }

                        Text(point.label)
                            .font(.caption2.weight(isToday || point.isActive ? .bold : .regular))
                            .foregroundStyle(isToday || point.isActive ? Theme.metallicGold : Theme.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(point.label)\(isToday ? ", Today" : ""): \(point.completedCount) completed workouts")
                }
            }
        }
        .padding(Theme.cardPadding)
        .royalCard(highlighted: stats.weeklyGoalProgress >= 1.0)
    }

    private var statisticsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: Theme.Spacing.md), GridItem(.flexible(), spacing: Theme.Spacing.md)],
            spacing: Theme.Spacing.md
        ) {
            StatCardView(
                title: "Completed",
                value: "\(stats.totalCompletedWorkouts)",
                systemImage: "checkmark.seal.fill",
                accentColor: Theme.completedStatus,
                isCompact: true
            )

            StatCardView(
                title: "Favorite Muscle",
                value: stats.favoriteMuscleGroup?.displayName ?? "—",
                systemImage: stats.favoriteMuscleGroup?.symbolName ?? "figure.strengthtraining.traditional",
                accentColor: Theme.metallicGold,
                isCompact: true
            )

            StatCardView(
                title: "Current Streak",
                value: "\(stats.currentStreak) \(stats.currentStreak == 1 ? "day" : "days")",
                systemImage: "flame.fill",
                accentColor: Theme.metallicGold,
                isCompact: true
            )

            StatCardView(
                title: "Training Volume",
                value: NumberFormatting.formatVolume(stats.totalTrainingVolumeKg, unit: settingsViewModel.weightUnit),
                systemImage: "scalemass.fill",
                accentColor: Theme.titaniumSilver,
                isCompact: true
            )

            StatCardView(
                title: "Total Duration",
                value: NumberFormatting.formatDuration(seconds: stats.totalDurationSeconds),
                systemImage: "clock.fill",
                accentColor: Theme.titaniumSilver,
                isCompact: true
            )

            StatCardView(
                title: "Weekly Active",
                value: "\(stats.weeklyActiveDays)/\(stats.weeklyGoalTarget)d",
                systemImage: "calendar.badge.checkmark",
                accentColor: Theme.completedStatus,
                isCompact: true
            )
        }
    }

    private var muscleSummaryCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Muscle Group Summary")
                .font(.headline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            if stats.muscleGroupSummaries.isEmpty {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "chart.bar.xaxis")
                        .foregroundStyle(Theme.metallicGold)
                    Text("Complete workouts to see your muscle group breakdown.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            } else {
                let topCount = max(1, stats.muscleGroupSummaries.first?.completedCount ?? 1)
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(stats.muscleGroupSummaries.prefix(4)) { summary in
                        VStack(spacing: 4) {
                            HStack(spacing: Theme.Spacing.sm) {
                                Image(systemName: summary.muscleGroup.symbolName)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(summary.muscleGroup.accentColor)
                                    .frame(width: 20)

                                Text(summary.muscleGroup.displayName)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Theme.primaryText)

                                Spacer()

                                Text("\(summary.completedCount) \(summary.completedCount == 1 ? "session" : "sessions")")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.metallicGold)
                            }

                            GeometryReader { proxy in
                                let ratio = CGFloat(summary.completedCount) / CGFloat(topCount)
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Theme.elevatedBackground)
                                    Capsule()
                                        .fill(summary.muscleGroup.accentColor.opacity(0.85))
                                        .frame(width: max(8, proxy.size.width * ratio))
                                }
                            }
                            .frame(height: 5)
                        }
                    }
                }
            }
        }
        .padding(Theme.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .royalCard()
    }

    private var recentWorkoutsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Text("Recent Workouts")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Theme.primaryText)

                Spacer()

                Button("View All", action: onViewAllWorkouts)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.metallicGold)
            }

            if recentWorkouts.isEmpty {
                EmptyStateView(
                    systemImage: "figure.strengthtraining.traditional",
                    title: "No Workouts Logged Yet",
                    message: "Tap \"Log New Workout\" above to record your first session."
                )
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
                                weightUnit: settingsViewModel.weightUnit
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
