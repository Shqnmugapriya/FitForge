import SwiftData
import SwiftUI

/// Dedicated workout management screen with date grouping, compact rows, search, filters, and sorting.
struct WorkoutListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Workout.workoutDate, order: .reverse) private var workouts: [Workout]

    @ObservedObject var viewModel: WorkoutListViewModel
    @ObservedObject var settingsViewModel: SettingsViewModel
    let onAddWorkout: () -> Void

    @State private var showDateFilterSheet = false

    private var groupedSections: [WorkoutListViewModel.DateSection] {
        viewModel.groupedWorkouts(from: workouts)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar

                if workouts.isEmpty {
                    ScrollView {
                        EmptyStateView(
                            systemImage: "dumbbell.fill",
                            title: "Your Logbook Is Empty",
                            message: "Record your first strength workout, cardio session, or rest day to begin tracking progress.",
                            actionTitle: "Add Workout",
                            action: onAddWorkout
                        )
                        .padding(Theme.screenPadding)
                    }
                    .contentMargins(.bottom, Theme.Spacing.lg, for: .scrollContent)
                } else if groupedSections.isEmpty {
                    ScrollView {
                        EmptyStateView(
                            systemImage: "magnifyingglass",
                            title: "No Matching Workouts",
                            message: "Try adjusting your search query, status, muscle group, or date range.",
                            actionTitle: "Clear Filters",
                            action: {
                                viewModel.clearFilters()
                            }
                        )
                        .padding(Theme.screenPadding)
                    }
                    .contentMargins(.bottom, Theme.Spacing.lg, for: .scrollContent)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: Theme.Spacing.md) {
                            ForEach(groupedSections) { section in
                                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                                    Text(section.title)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(Theme.interactiveText)
                                        .textCase(.uppercase)
                                        .tracking(0.6)
                                        .padding(.horizontal, 2)

                                    ForEach(section.workouts) { workout in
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
                        .padding(.horizontal, Theme.screenPadding)
                        .padding(.top, Theme.Spacing.md)
                        .padding(.bottom, Theme.Spacing.md)
                    }
                    .contentMargins(.bottom, Theme.Spacing.lg, for: .scrollContent)
                }
            }
            .royalScreenBackground()
            .navigationTitle("Workouts")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $viewModel.searchText, prompt: "Search exercise or muscle group")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onAddWorkout) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Theme.interactiveText)
                    }
                    .accessibilityLabel("Add Workout")
                }

                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Sort Order", selection: $viewModel.sortOrder) {
                            ForEach(WorkoutSortOrder.allCases) { order in
                                Label(order.rawValue, systemImage: "arrow.up.arrow.down")
                                    .tag(order)
                            }
                        }

                        Divider()

                        Button {
                            showDateFilterSheet = true
                        } label: {
                            Label(
                                viewModel.isDateRangeEnabled ? "Edit Date Range" : "Filter by Date Range",
                                systemImage: "calendar"
                            )
                        }

                        if viewModel.hasActiveFilters {
                            Button(role: .destructive) {
                                viewModel.clearFilters()
                            } label: {
                                Label("Clear All Filters", systemImage: "xmark.circle")
                            }
                        }
                    } label: {
                        Label("Filter", systemImage: viewModel.hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(Theme.interactiveText)
                    }
                    .accessibilityLabel("Sort and Filter Options")
                }
            }
            .sheet(isPresented: $showDateFilterSheet) {
                dateRangeFilterSheet
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.sm) {
                Menu {
                    Button("All Muscles") {
                        viewModel.selectedMuscleGroup = nil
                    }
                    ForEach(MuscleGroup.allCases) { group in
                        Button {
                            viewModel.selectedMuscleGroup = group
                        } label: {
                            Label(group.displayName, systemImage: group.symbolName)
                        }
                    }
                } label: {
                    filterChip(
                        title: viewModel.selectedMuscleGroup?.displayName ?? "Muscle Group",
                        isActive: viewModel.selectedMuscleGroup != nil
                    )
                }

                ForEach(WorkoutStatus.allCases) { status in
                    Button {
                        viewModel.selectedStatus = (viewModel.selectedStatus == status) ? nil : status
                    } label: {
                        filterChip(
                            title: status.displayName,
                            isActive: viewModel.selectedStatus == status
                        )
                    }
                    .buttonStyle(.plain)
                }

                if viewModel.isDateRangeEnabled {
                    Button {
                        viewModel.isDateRangeEnabled = false
                    } label: {
                        filterChip(title: "Date Range ×", isActive: true)
                    }
                    .buttonStyle(.plain)
                }

                if viewModel.hasActiveFilters {
                    Button("Clear") {
                        viewModel.clearFilters()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.interactiveText)
                    .padding(.horizontal, Theme.Spacing.xs)
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.vertical, Theme.Spacing.sm)
        }
        .background(Theme.elevatedBackground)
    }

    private func filterChip(title: String, isActive: Bool) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(isActive ? .white : Theme.primaryText)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? Theme.deepDenim : Theme.cardBackground)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isActive ? Theme.deepDenim : Theme.borderColor, lineWidth: 0.8)
            )
    }

    private var dateRangeFilterSheet: some View {
        NavigationStack {
            Form {
                Toggle("Enable Date Range Filter", isOn: $viewModel.isDateRangeEnabled)
                    .tint(Theme.denimBlue)
                    .listRowBackground(Theme.cardBackground)

                DatePicker("From", selection: $viewModel.startDate, displayedComponents: .date)
                    .tint(Theme.denimBlue)
                    .listRowBackground(Theme.cardBackground)

                DatePicker("To", selection: $viewModel.endDate, displayedComponents: .date)
                    .tint(Theme.denimBlue)
                    .listRowBackground(Theme.cardBackground)
            }
            .scrollContentBackground(.hidden)
            .royalScreenBackground()
            .navigationTitle("Date Range")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        showDateFilterSheet = false
                    }
                    .foregroundStyle(Theme.interactiveText)
                }
            }
        }
        .preferredColorScheme(settingsViewModel.appearance.preferredColorScheme)
        .presentationDetents([.medium])
    }
}
