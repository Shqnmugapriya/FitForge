import SwiftData
import SwiftUI

/// Searchable, filterable, and sortable All Exercises analytics screen inside Progress navigation.
struct ExerciseBreakdownView: View {
    @Query(sort: \Workout.workoutDate, order: .reverse) private var workouts: [Workout]
    @StateObject private var viewModel = ExerciseAnalyticsViewModel()

    let range: AnalyticsTimeRange
    @ObservedObject var settingsViewModel: SettingsViewModel

    private var completedInRange: [Workout] {
        let completed = workouts.filter { $0.status == .completed }
        return ProgressViewModel.filterCompletedWorkouts(
            completed,
            range: range,
            referenceDate: Date()
        )
    }

    private var allSummaries: [ExercisePerformanceSummary] {
        ExerciseAnalyticsEngine.buildExerciseSummaries(from: completedInRange)
    }

    private var filteredSummaries: [ExercisePerformanceSummary] {
        viewModel.filteredExercises(from: allSummaries)
    }

    private var dateRangeLabel: String {
        ProgressViewModel.dateRangeLabel(
            for: range,
            completedWorkouts: completedInRange,
            referenceDate: Date()
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            filterHeader

            if allSummaries.isEmpty {
                ScrollView {
                    EmptyStateView(
                        systemImage: "dumbbell.fill",
                        title: "No Exercises Recorded",
                        message: "Complete workouts in \(range.rawValue) to see exercise-by-exercise analytics."
                    )
                    .padding(Theme.screenPadding)
                }
            } else if filteredSummaries.isEmpty {
                ScrollView {
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No Matching Exercises",
                        message: "Try adjusting your search or muscle group filter.",
                        actionTitle: "Clear Filters",
                        action: {
                            viewModel.clearFilters()
                        }
                    )
                    .padding(Theme.screenPadding)
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: Theme.Spacing.sm) {
                        ForEach(filteredSummaries) { summary in
                            NavigationLink {
                                ExerciseProgressDetailView(
                                    exerciseKey: summary.key,
                                    range: range,
                                    settingsViewModel: settingsViewModel
                                )
                            } label: {
                                ExerciseAnalyticsRow(
                                    summary: summary,
                                    weightUnit: settingsViewModel.weightUnit,
                                    showSecondaryMetric: true
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, Theme.screenPadding)
                    .padding(.vertical, Theme.Spacing.md)
                }
            }
        }
        .royalScreenBackground()
        .navigationTitle("Exercise Breakdown")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .searchable(text: $viewModel.searchText, prompt: "Search exercise or muscle group")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort By", selection: $viewModel.sortOption) {
                        ForEach(ExerciseSortOption.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down.circle")
                        .foregroundStyle(Theme.metallicGold)
                }
                .accessibilityLabel("Sort Exercises")
            }
        }
    }

    private var filterHeader: some View {
        VStack(spacing: Theme.Spacing.xs) {
            HStack {
                Text("\(range.rawValue) • \(dateRangeLabel)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Text("\(filteredSummaries.count) \(filteredSummaries.count == 1 ? "exercise" : "exercises")")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.metallicGold)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, Theme.Spacing.sm)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.sm) {
                    filterChip(title: "All Muscles", isActive: viewModel.selectedMuscleGroup == nil) {
                        viewModel.selectedMuscleGroup = nil
                    }

                    ForEach(MuscleGroup.allCases) { group in
                        filterChip(
                            title: group.displayName,
                            isActive: viewModel.selectedMuscleGroup == group
                        ) {
                            viewModel.selectedMuscleGroup = (viewModel.selectedMuscleGroup == group) ? nil : group
                        }
                    }
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.vertical, Theme.Spacing.sm)
            }
        }
        .background(Theme.elevatedBackground)
    }

    private func filterChip(title: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isActive ? Theme.primaryBackground : Theme.titaniumSilver)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(isActive ? Theme.metallicGold : Theme.cardBackground)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(isActive ? Theme.metallicGold : Theme.titaniumBorderColor, lineWidth: 0.8)
                )
        }
        .buttonStyle(.plain)
    }
}
