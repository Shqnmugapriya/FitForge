import SwiftData
import XCTest
@testable import FitForge

@MainActor
final class WorkoutRepositoryTests: XCTestCase {
    func testCreateFetchEditDeleteAndPersistenceAcrossContexts() throws {
        let container = try WorkoutRepository.makeModelContainer(inMemory: true)
        let context1 = ModelContext(container)
        let repo1 = WorkoutRepository(modelContext: context1)

        let created = try repo1.createWorkout(
            exerciseName: "Barbell Bench Press",
            muscleGroup: .chest,
            sets: 4,
            repetitions: 8,
            weightKg: 80,
            durationSeconds: 2400,
            workoutDate: Date(),
            status: .planned,
            notes: "Focus on controlled eccentric"
        )
        XCTAssertEqual(created.trainingVolume, 2560, accuracy: 0.001)

        // Separate ModelContext against same container verifies SwiftData persistence
        let context2 = ModelContext(container)
        let repo2 = WorkoutRepository(modelContext: context2)
        let fetched = try repo2.fetchAllWorkouts()
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.exerciseName, "Barbell Bench Press")

        // Edit & status update
        let loaded = try XCTUnwrap(fetched.first)
        try repo2.updateWorkout(
            loaded,
            exerciseName: "Incline Bench Press",
            muscleGroup: .chest,
            sets: 4,
            repetitions: 10,
            weightKg: 70,
            durationSeconds: 2100,
            workoutDate: loaded.workoutDate,
            status: .completed,
            notes: "Updated"
        )

        let refetched = try repo1.fetchAllWorkouts()
        XCTAssertEqual(refetched.first?.exerciseName, "Incline Bench Press")
        XCTAssertEqual(refetched.first?.status, .completed)
        XCTAssertEqual(refetched.first?.trainingVolume ?? 0, 2800, accuracy: 0.001)

        // Delete
        try repo1.deleteWorkout(try XCTUnwrap(refetched.first))
        XCTAssertTrue(try repo2.fetchAllWorkouts().isEmpty)
    }

    func testSearchFilterAndSortWorkouts() throws {
        let container = try WorkoutRepository.makeModelContainer(inMemory: true)
        let repo = WorkoutRepository(modelContext: ModelContext(container))
        let now = Date()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now)!
        let lastWeek = Calendar.current.date(byAdding: .day, value: -7, to: now)!

        try repo.createWorkout(
            exerciseName: "Deadlift",
            muscleGroup: .back,
            sets: 3,
            repetitions: 5,
            weightKg: 140,
            durationSeconds: 1800,
            workoutDate: lastWeek,
            status: .completed,
            notes: ""
        )
        try repo.createWorkout(
            exerciseName: "Interval Run",
            muscleGroup: .cardio,
            sets: 0,
            repetitions: 0,
            weightKg: 0,
            durationSeconds: 1500,
            workoutDate: yesterday,
            status: .planned,
            notes: ""
        )
        try repo.createWorkout(
            exerciseName: "Rest & Mobility",
            muscleGroup: .fullBody,
            sets: 0,
            repetitions: 0,
            weightKg: 0,
            durationSeconds: 0,
            workoutDate: now,
            status: .restDay,
            notes: ""
        )

        // Search by exercise name
        let deadliftSearch = try repo.fetchWorkouts(
            matching: WorkoutFilterCriteria(searchText: "deadlift")
        )
        XCTAssertEqual(deadliftSearch.count, 1)

        // Search by muscle group name
        let cardioSearch = try repo.fetchWorkouts(
            matching: WorkoutFilterCriteria(searchText: "Cardio")
        )
        XCTAssertEqual(cardioSearch.count, 1)

        // Filter by status
        let planned = try repo.fetchWorkouts(
            matching: WorkoutFilterCriteria(status: .planned)
        )
        XCTAssertEqual(planned.first?.exerciseName, "Interval Run")

        // Sort oldest first
        let oldestFirst = try repo.fetchWorkouts(
            matching: WorkoutFilterCriteria(sortOrder: .oldestFirst)
        )
        XCTAssertEqual(oldestFirst.map(\.exerciseName), ["Deadlift", "Interval Run", "Rest & Mobility"])

        // Filter by date range
        let recentOnly = try repo.fetchWorkouts(
            matching: WorkoutFilterCriteria(startDate: yesterday, endDate: now)
        )
        XCTAssertEqual(recentOnly.count, 2)
    }

    func testWorkoutInputValidationAndRestDayBehavior() throws {
        let container = try WorkoutRepository.makeModelContainer(inMemory: true)
        let repo = WorkoutRepository(modelContext: ModelContext(container))

        // Invalid negative / NaN / empty name
        let formVM = WorkoutFormViewModel(repository: repo, hapticService: MockHapticService())
        formVM.exerciseName = "   "
        XCTAssertFalse(formVM.save())
        XCTAssertNotNil(formVM.errorMessage)

        formVM.exerciseName = "Squat"
        formVM.weightKgText = "-50"
        XCTAssertFalse(formVM.save())

        formVM.weightKgText = "NaN"
        XCTAssertFalse(formVM.save())

        // Valid cardio without sets/reps
        formVM.exerciseName = "Treadmill Tempo"
        formVM.muscleGroup = .cardio
        formVM.setsText = "0"
        formVM.repetitionsText = "0"
        formVM.weightKgText = "0"
        formVM.durationMinutesText = "35"
        XCTAssertTrue(formVM.save())

        // Valid Rest Day without requiring exercise metrics
        let restVM = WorkoutFormViewModel(repository: repo, hapticService: MockHapticService())
        restVM.status = .restDay
        restVM.exerciseName = ""
        restVM.setsText = ""
        restVM.repetitionsText = ""
        restVM.weightKgText = ""
        restVM.durationMinutesText = ""
        XCTAssertTrue(restVM.save())

        let saved = try repo.fetchAllWorkouts()
        XCTAssertEqual(saved.count, 2)
        let restEntry = saved.first { $0.status == .restDay }
        XCTAssertEqual(restEntry?.trainingVolume, 0)
    }

    func testFormDirtyStateAndLocaleDecimalWeightParsing() throws {
        let container = try WorkoutRepository.makeModelContainer(inMemory: true)
        let repo = WorkoutRepository(modelContext: ModelContext(container))

        let newFormVM = WorkoutFormViewModel(repository: repo, hapticService: MockHapticService())
        XCTAssertFalse(newFormVM.hasUnsavedChanges)

        newFormVM.exerciseName = "Romanian Deadlift"
        newFormVM.weightKgText = "72,5"
        XCTAssertTrue(newFormVM.hasUnsavedChanges)
        XCTAssertTrue(newFormVM.save())

        let saved = try XCTUnwrap(try repo.fetchAllWorkouts().first)
        XCTAssertEqual(saved.weightKg, 72.5, accuracy: 0.001)

        let editFormVM = WorkoutFormViewModel(
            existingWorkout: saved,
            repository: repo,
            hapticService: MockHapticService()
        )
        XCTAssertFalse(editFormVM.hasUnsavedChanges)
        editFormVM.notes = "Added pause at bottom"
        XCTAssertTrue(editFormVM.hasUnsavedChanges)
        XCTAssertTrue(editFormVM.save())
    }
}
