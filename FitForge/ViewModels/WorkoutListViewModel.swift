import Foundation

/// ViewModel managing search, muscle group/status/date filters, sorting, and date grouping for WorkoutListView.
@MainActor
final class WorkoutListViewModel: ObservableObject {
    struct DateSection: Identifiable {
        let dayStart: Date
        let title: String
        let workouts: [Workout]

        var id: Date { dayStart }
    }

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

    func groupedWorkouts(
        from allWorkouts: [Workout],
        calendar: Calendar = .current
    ) -> [DateSection] {
        let filtered = filteredWorkouts(from: allWorkouts)
        var buckets: [Date: [Workout]] = [:]

        for workout in filtered {
            let dayStart = calendar.startOfDay(for: workout.workoutDate)
            buckets[dayStart, default: []].append(workout)
        }

        let sortedDays = buckets.keys.sorted { lhs, rhs in
            sortOrder == .newestFirst ? lhs > rhs : lhs < rhs
        }

        return sortedDays.map { day in
            DateSection(
                dayStart: day,
                title: DateUtilities.shortFormattedDate(day, calendar: calendar),
                workouts: buckets[day] ?? []
            )
        }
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
