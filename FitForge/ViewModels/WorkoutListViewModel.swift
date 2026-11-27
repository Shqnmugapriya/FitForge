import Foundation

/// ViewModel managing search, muscle group/status/date filters, sorting, and empty states for WorkoutListView.
@MainActor
final class WorkoutListViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var selectedMuscleGroup: MuscleGroup? = nil
    @Published var selectedStatus: WorkoutStatus? = nil
    @Published var isDateRangeEnabled: Bool = false
    @Published var startDate: Date = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @Published var endDate: Date = Date()
    @Published var sortOrder: WorkoutSortOrder = .newestFirst

    var criteria: WorkoutFilterCriteria {
        WorkoutFilterCriteria(
            searchText: searchText,
            muscleGroup: selectedMuscleGroup,
            status: selectedStatus,
            startDate: isDateRangeEnabled ? startDate : nil,
            endDate: isDateRangeEnabled ? endDate : nil,
            sortOrder: sortOrder
        )
    }

    var hasActiveFilters: Bool {
        criteria.hasActiveFilters
    }

    func filteredWorkouts(from allWorkouts: [Workout]) -> [Workout] {
        WorkoutRepository.filter(workouts: allWorkouts, criteria: criteria)
    }

    func clearFilters() {
        searchText = ""
        selectedMuscleGroup = nil
        selectedStatus = nil
        isDateRangeEnabled = false
        startDate = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        endDate = Date()
        sortOrder = .newestFirst
    }
}
