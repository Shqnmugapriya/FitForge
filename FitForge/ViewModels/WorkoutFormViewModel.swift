import Foundation

/// ViewModel handling validation, dirty-state tracking, and SwiftData persistence for adding or editing a Workout.
@MainActor
final class WorkoutFormViewModel: ObservableObject {
    @Published var exerciseName: String
    @Published var muscleGroup: MuscleGroup
    @Published var setsText: String
    @Published var repetitionsText: String
    @Published var weightKgText: String
    @Published var durationMinutesText: String
    @Published var workoutDate: Date
    @Published var status: WorkoutStatus
    @Published var notes: String

    @Published var errorMessage: String?
    @Published private(set) var isSaving: Bool = false

    let existingWorkout: Workout?
    private let repository: WorkoutRepositoryProtocol
    private let hapticService: HapticServicing

    private let initialExerciseName: String
    private let initialMuscleGroup: MuscleGroup
    private let initialSetsText: String
    private let initialRepetitionsText: String
    private let initialWeightKgText: String
    private let initialDurationMinutesText: String
    private let initialWorkoutDate: Date
    private let initialStatus: WorkoutStatus
    private let initialNotes: String

    var isEditing: Bool { existingWorkout != nil }
    var isRestDay: Bool { status == .restDay }
    var isCardio: Bool { muscleGroup == .cardio }

    var hasUnsavedChanges: Bool {
        exerciseName != initialExerciseName ||
        muscleGroup != initialMuscleGroup ||
        setsText != initialSetsText ||
        repetitionsText != initialRepetitionsText ||
        weightKgText != initialWeightKgText ||
        durationMinutesText != initialDurationMinutesText ||
        abs(workoutDate.timeIntervalSince(initialWorkoutDate)) > 1.0 ||
        status != initialStatus ||
        notes != initialNotes
    }

    init(
        existingWorkout: Workout? = nil,
        repository: WorkoutRepositoryProtocol,
        hapticService: HapticServicing? = nil
    ) {
        self.existingWorkout = existingWorkout
        self.repository = repository
        self.hapticService = hapticService ?? HapticService.shared

        let startName: String
        let startGroup: MuscleGroup
        let startSets: String
        let startReps: String
        let startWeight: String
        let startDuration: String
        let startDate: Date
        let startStatus: WorkoutStatus
        let startNotes: String

        if let workout = existingWorkout {
            startName = workout.exerciseName
            startGroup = workout.muscleGroup
            startSets = workout.sets > 0 ? String(workout.sets) : ""
            startReps = workout.repetitions > 0 ? String(workout.repetitions) : ""
            startWeight = workout.weightKg > 0 ? Self.formatEditableWeight(workout.weightKg) : ""
            let mins = workout.durationSeconds / 60
            startDuration = mins > 0 ? String(mins) : ""
            startDate = workout.workoutDate
            startStatus = workout.status
            startNotes = workout.notes
        } else {
            startName = ""
            startGroup = .chest
            startSets = "3"
            startReps = "10"
            startWeight = ""
            startDuration = "30"
            startDate = Date()
            startStatus = .completed
            startNotes = ""
        }

        self.exerciseName = startName
        self.muscleGroup = startGroup
        self.setsText = startSets
        self.repetitionsText = startReps
        self.weightKgText = startWeight
        self.durationMinutesText = startDuration
        self.workoutDate = startDate
        self.status = startStatus
        self.notes = startNotes

        self.initialExerciseName = startName
        self.initialMuscleGroup = startGroup
        self.initialSetsText = startSets
        self.initialRepetitionsText = startReps
        self.initialWeightKgText = startWeight
        self.initialDurationMinutesText = startDuration
        self.initialWorkoutDate = startDate
        self.initialStatus = startStatus
        self.initialNotes = startNotes
    }

    /// Validates user input and saves a new or edited workout record.
    func save() -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        errorMessage = nil

        defer { isSaving = false }

        let validationInput = ValidationUtilities.WorkoutValidationInput(
            exerciseName: exerciseName,
            muscleGroup: muscleGroup,
            status: status,
            setsText: setsText,
            repetitionsText: repetitionsText,
            weightKgText: weightKgText,
            durationMinutesText: durationMinutesText,
            notes: notes
        )

        switch ValidationUtilities.validateWorkout(validationInput) {
        case .failure(let validationError):
            errorMessage = validationError.localizedDescription
            hapticService.notification(.warning)
            return false

        case .success(let validated):
            do {
                if let existingWorkout {
                    try repository.updateWorkout(
                        existingWorkout,
                        exerciseName: validated.exerciseName,
                        muscleGroup: muscleGroup,
                        sets: validated.sets,
                        repetitions: validated.repetitions,
                        weightKg: validated.weightKg,
                        durationSeconds: validated.durationSeconds,
                        workoutDate: workoutDate,
                        status: status,
                        notes: validated.notes
                    )
                } else {
                    try repository.createWorkout(
                        exerciseName: validated.exerciseName,
                        muscleGroup: muscleGroup,
                        sets: validated.sets,
                        repetitions: validated.repetitions,
                        weightKg: validated.weightKg,
                        durationSeconds: validated.durationSeconds,
                        workoutDate: workoutDate,
                        status: status,
                        notes: validated.notes
                    )
                }
                hapticService.notification(.success)
                return true
            } catch {
                errorMessage = error.localizedDescription
                hapticService.notification(.error)
                return false
            }
        }
    }

    private static func formatEditableWeight(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(format: "%.1f", value)
    }
}
