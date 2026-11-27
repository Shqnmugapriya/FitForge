import Foundation
import SwiftData

enum WorkoutSortOrder: String, CaseIterable, Identifiable {
    case newestFirst = "Newest First"
    case oldestFirst = "Oldest First"

    var id: String { rawValue }
}

struct WorkoutFilterCriteria: Equatable {
    var searchText: String = ""
    var muscleGroup: MuscleGroup? = nil
    var status: WorkoutStatus? = nil
    var startDate: Date? = nil
    var endDate: Date? = nil
    var sortOrder: WorkoutSortOrder = .newestFirst

    var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        muscleGroup != nil ||
        status != nil ||
        startDate != nil ||
        endDate != nil ||
        sortOrder != .newestFirst
    }
}

enum WorkoutRepositoryError: LocalizedError {
    case saveFailed(String)
    case fetchFailed(String)
    case deleteFailed(String)

    var errorDescription: String? {
        switch self {
        case .saveFailed(let reason):
            return "Unable to save workout changes: \(reason)"
        case .fetchFailed(let reason):
            return "Unable to load workouts: \(reason)"
        case .deleteFailed(let reason):
            return "Unable to delete workout: \(reason)"
        }
    }
}

@MainActor
protocol WorkoutRepositoryProtocol {
    @discardableResult
    func createWorkout(
        exerciseName: String,
        muscleGroup: MuscleGroup,
        sets: Int,
        repetitions: Int,
        weightKg: Double,
        durationSeconds: Int,
        workoutDate: Date,
        status: WorkoutStatus,
        notes: String
    ) throws -> Workout

    func fetchAllWorkouts() throws -> [Workout]
    func fetchWorkouts(matching criteria: WorkoutFilterCriteria) throws -> [Workout]

    func updateWorkout(
        _ workout: Workout,
        exerciseName: String,
        muscleGroup: MuscleGroup,
        sets: Int,
        repetitions: Int,
        weightKg: Double,
        durationSeconds: Int,
        workoutDate: Date,
        status: WorkoutStatus,
        notes: String
    ) throws

    func updateStatus(for workout: Workout, to status: WorkoutStatus) throws
    func deleteWorkout(_ workout: Workout) throws
}

/// SwiftData persistence repository for FitForge workout records.
@MainActor
final class WorkoutRepository: WorkoutRepositoryProtocol {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    static func makeModelContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([Workout.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [config])
    }

    @discardableResult
    func createWorkout(
        exerciseName: String,
        muscleGroup: MuscleGroup,
        sets: Int,
        repetitions: Int,
        weightKg: Double,
        durationSeconds: Int,
        workoutDate: Date,
        status: WorkoutStatus,
        notes: String
    ) throws -> Workout {
        let now = Date()
        let workout = Workout(
            exerciseName: exerciseName,
            muscleGroup: muscleGroup,
            sets: sets,
            repetitions: repetitions,
            weightKg: weightKg,
            durationSeconds: durationSeconds,
            workoutDate: workoutDate,
            status: status,
            notes: notes,
            createdAt: now,
            updatedAt: now
        )
        modelContext.insert(workout)
        do {
            try modelContext.save()
            return workout
        } catch {
            modelContext.rollback()
            throw WorkoutRepositoryError.saveFailed(error.localizedDescription)
        }
    }

    func fetchAllWorkouts() throws -> [Workout] {
        let descriptor = FetchDescriptor<Workout>(
            sortBy: [
                SortDescriptor(\.workoutDate, order: .reverse),
                SortDescriptor(\.createdAt, order: .reverse)
            ]
        )
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            throw WorkoutRepositoryError.fetchFailed(error.localizedDescription)
        }
    }

    func fetchWorkouts(matching criteria: WorkoutFilterCriteria) throws -> [Workout] {
        let all = try fetchAllWorkouts()
        return Self.filter(workouts: all, criteria: criteria)
    }

    func updateWorkout(
        _ workout: Workout,
        exerciseName: String,
        muscleGroup: MuscleGroup,
        sets: Int,
        repetitions: Int,
        weightKg: Double,
        durationSeconds: Int,
        workoutDate: Date,
        status: WorkoutStatus,
        notes: String
    ) throws {
        workout.exerciseName = exerciseName
        workout.muscleGroup = muscleGroup
        workout.sets = max(0, sets)
        workout.repetitions = max(0, repetitions)
        workout.weightKg = weightKg.isFinite ? max(0, weightKg) : 0
        workout.durationSeconds = max(0, durationSeconds)
        workout.workoutDate = workoutDate
        workout.status = status
        workout.notes = notes
        workout.updatedAt = Date()

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw WorkoutRepositoryError.saveFailed(error.localizedDescription)
        }
    }

    func updateStatus(for workout: Workout, to status: WorkoutStatus) throws {
        workout.status = status
        workout.updatedAt = Date()
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw WorkoutRepositoryError.saveFailed(error.localizedDescription)
        }
    }

    func deleteWorkout(_ workout: Workout) throws {
        modelContext.delete(workout)
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw WorkoutRepositoryError.deleteFailed(error.localizedDescription)
        }
    }

    /// Pure filtering & sorting function shared by repository queries and ViewModels.
    static func filter(
        workouts: [Workout],
        criteria: WorkoutFilterCriteria,
        calendar: Calendar = .current
    ) -> [Workout] {
        let trimmedQuery = criteria.searchText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let startDay = criteria.startDate.map { calendar.startOfDay(for: $0) }
        let endDayEnd: Date? = criteria.endDate.flatMap {
            let start = calendar.startOfDay(for: $0)
            return calendar.date(byAdding: DateComponents(day: 1, second: -1), to: start)
        }

        let filtered = workouts.filter { workout in
            if !trimmedQuery.isEmpty {
                let matchesName = workout.exerciseName.lowercased().contains(trimmedQuery)
                let matchesGroup = workout.muscleGroup.displayName.lowercased().contains(trimmedQuery)
                guard matchesName || matchesGroup else { return false }
            }

            if let muscleGroup = criteria.muscleGroup, workout.muscleGroup != muscleGroup {
                return false
            }

            if let status = criteria.status, workout.status != status {
                return false
            }

            if let startDay, workout.workoutDate < startDay {
                return false
            }

            if let endDayEnd, workout.workoutDate > endDayEnd {
                return false
            }

            return true
        }

        return filtered.sorted { lhs, rhs in
            if lhs.workoutDate == rhs.workoutDate {
                return criteria.sortOrder == .newestFirst
                    ? lhs.createdAt > rhs.createdAt
                    : lhs.createdAt < rhs.createdAt
            }
            return criteria.sortOrder == .newestFirst
                ? lhs.workoutDate > rhs.workoutDate
                : lhs.workoutDate < rhs.workoutDate
        }
    }
}
