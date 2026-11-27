import Foundation
import SwiftUI

/// Manages non-sensitive fitness and appearance preferences persisted in UserDefaults.
@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var weeklyWorkoutGoal: Int {
        didSet {
            let clamped = min(max(weeklyWorkoutGoal, AppConstants.minWeeklyWorkoutGoal), AppConstants.maxWeeklyWorkoutGoal)
            if clamped != weeklyWorkoutGoal {
                weeklyWorkoutGoal = clamped
                return
            }
            userDefaults.set(clamped, forKey: AppConstants.weeklyWorkoutGoalKey)
        }
    }

    @Published var weightUnit: WeightDisplayUnit {
        didSet {
            userDefaults.set(weightUnit.rawValue, forKey: AppConstants.weightUnitKey)
        }
    }

    @Published var appearance: AppAppearance {
        didSet {
            userDefaults.set(appearance.rawValue, forKey: AppConstants.appearanceKey)
        }
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        let savedGoal = userDefaults.integer(forKey: AppConstants.weeklyWorkoutGoalKey)
        if (AppConstants.minWeeklyWorkoutGoal...AppConstants.maxWeeklyWorkoutGoal).contains(savedGoal) {
            self.weeklyWorkoutGoal = savedGoal
        } else {
            self.weeklyWorkoutGoal = AppConstants.defaultWeeklyWorkoutGoal
        }

        if let rawUnit = userDefaults.string(forKey: AppConstants.weightUnitKey),
           let parsedUnit = WeightDisplayUnit(rawValue: rawUnit) {
            self.weightUnit = parsedUnit
        } else {
            self.weightUnit = .kilograms
        }

        if let rawAppearance = userDefaults.string(forKey: AppConstants.appearanceKey),
           let parsedAppearance = AppAppearance(rawValue: rawAppearance) {
            self.appearance = parsedAppearance
        } else {
            // Default to Dark Mode for fresh installations and existing installs without saved preference.
            self.appearance = .dark
        }
    }
}
