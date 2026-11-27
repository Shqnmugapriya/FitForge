import Foundation

/// ViewModel handling validation and SwiftData persistence for adding or editing a Workout.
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

    var isEditing: Bool { existingWorkout != nil }
    var isRestDay: Bool { status == .restDay }
    var isCardio: Bool { muscleGroup == .cardio }

    init(
        existingWorkout: Workout? = nil,
        repository: WorkoutRepositoryProtocol,
        hapticService: HapticServicing? = nil
    ) {
        self.existingWorkout = existingWorkout
        self.repository = repository
        self.hapticService = hapticService ?? HapticService.shared

        if let workout = existingWorkout {
            self.exerciseName = workout.exerciseName
            self.muscleGroup = workout.muscleGroup
            self.setsText = workout.sets > 0 ? String(workout.sets) : ""
            self.repetitionsText = workout.repetitions > 0 ? String(workout.repetitions) : ""
            self.weightKgText = workout.weightKg > 0 ? Self.formatEditableWeight(workout.weightKg) : ""
            let mins = workout.durationSeconds / 60
            self.durationMinutesText = mins > 0 ? String(mins) : ""
            self.workoutDate = workout.workoutDate
            self.status = workout.status
            self.notes = workout.notes
        } else {
            self.exerciseName = ""
            self.muscleGroup = .chest
            self.setsText = "3"
            self.repetitionsText = "10"
            self.weightKgText = ""
            self.durationMinutesText = "30"
            self.workoutDate = Date()
            self.status = .completed
            self.notes = ""
        }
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
