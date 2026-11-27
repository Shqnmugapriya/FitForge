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
        viewModel.recentWorkouts(from: workouts, limit: 4)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.sectionSpacing) {
                    headerCard
                    weeklyGoalAndActivityCard
                    statisticsGrid
                    muscleSummaryCard
                    recentWorkoutsSection
                }
                .padding(Theme.screenPadding)
            }
            .royalScreenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 8) {
                        FitForgeEmblemView(size: 28)
                        HStack(spacing: 0) {
                            Text("FIT")
                                .font(.headline.weight(.heavy))
                                .foregroundStyle(Theme.primaryText)
                            Text("FORGE")
                                .font(.headline.weight(.heavy))
                                .foregroundStyle(Theme.metallicGold)
                        }
                        .tracking(1.5)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            showSecuritySheet = true
                        } label: {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(Theme.titaniumSilver)
                        }
                        .accessibilityLabel("Security Settings")

                        Button(action: onAddWorkout) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Theme.metallicGold)
                        }
                        .accessibilityLabel("Quick Add Workout")
                    }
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

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(DateUtilities.greeting())
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Theme.primaryText)

                    Text(DateUtilities.formattedDate(Date()))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.metallicGold)
                }

                Spacer()

                Button {
                    showSecuritySheet = true
                } label: {
                    Label("Locked", systemImage: "checkmark.shield.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.completedStatus)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.completedStatus.opacity(0.14)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Security Settings")
            }

            Text(DateUtilities.motivationMessage())
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)

            PrimaryButton(title: "Log New Workout", systemImage: "plus.circle.fill", action: onAddWorkout)
        }
        .padding(Theme.cardPadding)
        .royalCard(highlighted: true)
    }

    private var weeklyGoalAndActivityCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                GoalProgressView(
                    completedDays: stats.weeklyActiveDays,
                    goalDays: stats.weeklyGoalTarget,
                    size: 86,
                    lineWidth: 8
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("Weekly Activity")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(Theme.primaryText)

                    Text("\(stats.weeklyActiveDays) of \(stats.weeklyGoalTarget) active days this week")
                        .font(.subheadline)
                        .foregroundStyle(Theme.metallicGold)

                    Text(stats.weeklyGoalProgress >= 1.0 ? "Weekly target achieved!" : "Completed workouts count toward your active days.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer(minLength: 0)
            }

            Divider()
                .overlay(Theme.titaniumBorderColor)

            HStack(spacing: 8) {
                ForEach(stats.weeklyActivityPoints) { point in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(point.isActive ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.elevatedBackground))
                            .frame(height: point.isActive ? 34 : 18)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(
                                        point.isActive ? Theme.metallicGold : Theme.titaniumBorderColor,
                                        lineWidth: 0.8
                                    )
                            )
                            .frame(height: 36, alignment: .bottom)

                        Text(point.label)
                            .font(.caption2.weight(point.isActive ? .bold : .regular))
                            .foregroundStyle(point.isActive ? Theme.metallicGold : Theme.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(point.label): \(point.completedCount) completed workouts")
                }
            }
        }
        .padding(Theme.cardPadding)
        .royalCard()
    }

    private var statisticsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
            spacing: 12
        ) {
            StatCardView(
                title: "Completed Workouts",
                value: "\(stats.totalCompletedWorkouts)",
                subtitle: "All-time finished",
                systemImage: "checkmark.seal.fill",
                accentColor: Theme.completedStatus
            )

            StatCardView(
                title: "Favorite Muscle",
                value: stats.favoriteMuscleGroup?.displayName ?? "—",
                subtitle: stats.favoriteMuscleGroup != nil ? "Most trained" : "Log a workout",
                systemImage: stats.favoriteMuscleGroup?.symbolName ?? "figure.strengthtraining.traditional",
                accentColor: Theme.metallicGold
            )

            StatCardView(
                title: "Current Streak",
                value: "\(stats.currentStreak) \(stats.currentStreak == 1 ? "day" : "days")",
                subtitle: "Consecutive active days",
                systemImage: "flame.fill",
                accentColor: Theme.metallicGold
            )

            StatCardView(
                title: "Training Volume",
                value: NumberFormatting.formatVolume(stats.totalTrainingVolumeKg, unit: settingsViewModel.weightUnit),
                subtitle: "\(stats.totalSetsCompleted) total sets",
                systemImage: "scalemass.fill",
                accentColor: Theme.titaniumSilver
            )

            StatCardView(
                title: "Total Duration",
                value: NumberFormatting.formatDuration(seconds: stats.totalDurationSeconds),
                subtitle: "Active time logged",
                systemImage: "clock.fill",
                accentColor: Theme.titaniumSilver
            )

            StatCardView(
                title: "Weekly Active Days",
                value: "\(stats.weeklyActiveDays)",
                subtitle: "Goal: \(stats.weeklyGoalTarget) days",
                systemImage: "calendar.badge.checkmark",
                accentColor: Theme.completedStatus
            )
        }
    }

    private var muscleSummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Muscle Group Summary")
                .font(.headline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)

            if stats.muscleGroupSummaries.isEmpty {
                Text("Complete workouts to see your muscle group breakdown.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            } else {
                VStack(spacing: 10) {
                    ForEach(stats.muscleGroupSummaries.prefix(4)) { summary in
                        HStack(spacing: 12) {
                            Image(systemName: summary.muscleGroup.symbolName)
                                .foregroundStyle(summary.muscleGroup.accentColor)
                                .frame(width: 24)

                            Text(summary.muscleGroup.displayName)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Theme.primaryText)

                            Spacer()

                            Text("\(summary.completedCount) \(summary.completedCount == 1 ? "session" : "sessions")")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.metallicGold)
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
        VStack(alignment: .leading, spacing: 12) {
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
                    title: "No Workouts Yet",
                    message: "Tap \"Log New Workout\" above to record your first session.",
                    actionTitle: "Add Workout",
                    action: onAddWorkout
                )
            } else {
                VStack(spacing: 10) {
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
