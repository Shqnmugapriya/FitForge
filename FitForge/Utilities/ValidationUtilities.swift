import Foundation

/// Validation helpers for credentials (PIN & Pattern) and workout input.
enum ValidationUtilities {
    // MARK: - Credential Validation

    enum CredentialValidationResult: Equatable {
        case valid
        case invalid(String)

        var isValid: Bool {
            if case .valid = self { return true }
            return false
        }

        var errorMessage: String? {
            if case .invalid(let message) = self { return message }
            return nil
        }
    }

    /// Validates a 6-digit PIN and rejects weak sequences/repetitions.
    static func validatePIN(_ pin: String) -> CredentialValidationResult {
        guard pin.count == AppConstants.pinLength else {
            return .invalid("PIN must be exactly \(AppConstants.pinLength) digits.")
        }
        guard pin.allSatisfy(\.isNumber) else {
            return .invalid("PIN may contain digits 0–9 only.")
        }
        if AppConstants.weakPINs.contains(pin) {
            return .invalid("This PIN is too easy to guess. Choose a stronger 6-digit PIN.")
        }
        if Set(pin).count == 1 {
            return .invalid("Avoid repeating the same digit.")
        }
        if isSequentialDigits(pin) {
            return .invalid("Avoid simple sequential numbers.")
        }
        return .valid
    }

    /// Checks whether all digits step strictly by +1 or -1.
    private static func isSequentialDigits(_ pin: String) -> Bool {
        let digits = pin.compactMap { Int(String($0)) }
        guard digits.count == pin.count, digits.count >= 4 else { return false }
        let ascending = zip(digits, digits.dropFirst()).allSatisfy { $1 - $0 == 1 }
        let descending = zip(digits, digits.dropFirst()).allSatisfy { $0 - $1 == 1 }
        return ascending || descending
    }

    /// Validates a 3×3 pattern sequence of node indices 0...8.
    static func validatePattern(_ nodes: [Int]) -> CredentialValidationResult {
        guard nodes.count >= AppConstants.patternMinimumNodes else {
            return .invalid("Connect at least \(AppConstants.patternMinimumNodes) dots.")
        }
        guard nodes.allSatisfy({ (0..<9).contains($0) }) else {
            return .invalid("Pattern contains an invalid grid node.")
        }
        guard Set(nodes).count == nodes.count else {
            return .invalid("Pattern nodes cannot be repeated.")
        }
        return .valid
    }

    /// Serializes pattern nodes into a canonical string for PBKDF2 derivation.
    static func canonicalPatternString(_ nodes: [Int]) -> String {
        nodes.map(String.init).joined(separator: "-")
    }

    // MARK: - Workout Input Validation

    struct WorkoutValidationInput {
        let exerciseName: String
        let muscleGroup: MuscleGroup
        let status: WorkoutStatus
        let setsText: String
        let repetitionsText: String
        let weightKgText: String
        let durationMinutesText: String
        let notes: String
    }

    struct ValidatedWorkoutValues: Equatable {
        let exerciseName: String
        let sets: Int
        let repetitions: Int
        let weightKg: Double
        let durationSeconds: Int
        let notes: String
    }

    enum WorkoutValidationError: LocalizedError, Equatable {
        case emptyExerciseName
        case exerciseNameTooLong
        case invalidSets
        case invalidRepetitions
        case invalidWeight
        case invalidDuration
        case missingWorkoutMetrics
        case notesTooLong

        var errorDescription: String? {
            switch self {
            case .emptyExerciseName:
                return "Please enter an exercise or session name."
            case .exerciseNameTooLong:
                return "Exercise name must be \(AppConstants.maxExerciseNameLength) characters or fewer."
            case .invalidSets:
                return "Sets must be a whole number between 0 and \(AppConstants.maxSets)."
            case .invalidRepetitions:
                return "Repetitions must be a whole number between 0 and \(AppConstants.maxRepetitions)."
            case .invalidWeight:
                return "Weight must be a valid non-negative number up to \(Int(AppConstants.maxWeightKg)) kg."
            case .invalidDuration:
                return "Duration must be a whole number of minutes between 0 and \(AppConstants.maxDurationSeconds / 60)."
            case .missingWorkoutMetrics:
                return "Enter sets & reps for strength training or a duration greater than 0 minutes."
            case .notesTooLong:
                return "Notes must be \(AppConstants.maxNotesLength) characters or fewer."
            }
        }
    }

    /// Validates workout fields for strength, cardio, and rest-day entries.
    static func validateWorkout(_ input: WorkoutValidationInput) -> Result<ValidatedWorkoutValues, WorkoutValidationError> {
        let trimmedNotes = input.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedNotes.count > AppConstants.maxNotesLength {
            return .failure(.notesTooLong)
        }

        // Rest Day entries do not require exercise metrics.
        if input.status == .restDay {
            let trimmedName = input.exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
            let resolvedName = trimmedName.isEmpty ? "Active Recovery & Rest" : trimmedName
            if resolvedName.count > AppConstants.maxExerciseNameLength {
                return .failure(.exerciseNameTooLong)
            }
            return .success(
                ValidatedWorkoutValues(
                    exerciseName: resolvedName,
                    sets: 0,
                    repetitions: 0,
                    weightKg: 0,
                    durationSeconds: 0,
                    notes: trimmedNotes
                )
            )
        }

        let trimmedName = input.exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return .failure(.emptyExerciseName)
        }
        guard trimmedName.count <= AppConstants.maxExerciseNameLength else {
            return .failure(.exerciseNameTooLong)
        }

        guard let sets = parseWholeNumber(input.setsText, max: AppConstants.maxSets) else {
            return .failure(.invalidSets)
        }
        guard let reps = parseWholeNumber(input.repetitionsText, max: AppConstants.maxRepetitions) else {
            return .failure(.invalidRepetitions)
        }
        guard let weightKg = parseNonNegativeDouble(input.weightKgText, max: AppConstants.maxWeightKg) else {
            return .failure(.invalidWeight)
        }
        guard let durationMinutes = parseWholeNumber(input.durationMinutesText, max: AppConstants.maxDurationSeconds / 60) else {
            return .failure(.invalidDuration)
        }

        let durationSeconds = durationMinutes * 60

        // Cardio requires duration > 0 (or sets/reps if interval-based); strength requires sets & reps or duration.
        if input.muscleGroup == .cardio {
            guard durationSeconds > 0 || (sets > 0 && reps > 0) else {
                return .failure(.missingWorkoutMetrics)
            }
        } else {
            let hasStrengthMetrics = sets > 0 && reps > 0
            let hasDurationMetric = durationSeconds > 0
            guard hasStrengthMetrics || hasDurationMetric else {
                return .failure(.missingWorkoutMetrics)
            }
        }

        return .success(
            ValidatedWorkoutValues(
                exerciseName: trimmedName,
                sets: sets,
                repetitions: reps,
                weightKg: weightKg,
                durationSeconds: durationSeconds,
                notes: trimmedNotes
            )
        )
    }

    private static func parseWholeNumber(_ text: String, max: Int) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return 0 }
        guard let value = Int(trimmed), value >= 0, value <= max else {
            return nil
        }
        return value
    }

    private static func parseNonNegativeDouble(_ text: String, max: Double) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return 0.0 }

        let localeDecimal = Locale.current.decimalSeparator ?? "."
        let normalized = trimmed
            .replacingOccurrences(of: localeDecimal, with: ".")
            .replacingOccurrences(of: ",", with: ".")

        guard let value = Double(normalized),
              value.isFinite,
              !value.isNaN,
              value >= 0.0,
              value <= max else {
            return nil
        }
        return value
    }
}
