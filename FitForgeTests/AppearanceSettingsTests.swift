import SwiftUI
import XCTest
@testable import FitForge

@MainActor
final class AppearanceSettingsTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUpWithError() throws {
        suiteName = "FitForgeAppearanceTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
    }

    func testDefaultAppearanceIsDarkMode() {
        let vm = SettingsViewModel(userDefaults: defaults)
        XCTAssertEqual(vm.appearance, .dark)
        XCTAssertEqual(vm.appearance.preferredColorScheme, .dark)
    }

    func testAppearanceModeColorSchemeMapping() {
        XCTAssertEqual(AppAppearance.dark.preferredColorScheme, .dark)
        XCTAssertEqual(AppAppearance.light.preferredColorScheme, .light)
        XCTAssertNil(AppAppearance.system.preferredColorScheme)
    }

    func testAppearanceSelectionPersistsAcrossReinitialization() {
        var vm = SettingsViewModel(userDefaults: defaults)
        vm.appearance = .light
        XCTAssertEqual(defaults.string(forKey: AppConstants.appearanceKey), AppAppearance.light.rawValue)

        vm = SettingsViewModel(userDefaults: defaults)
        XCTAssertEqual(vm.appearance, .light)
        XCTAssertEqual(vm.appearance.preferredColorScheme, .light)

        vm.appearance = .system
        vm = SettingsViewModel(userDefaults: defaults)
        XCTAssertEqual(vm.appearance, .system)
        XCTAssertNil(vm.appearance.preferredColorScheme)
    }

    func testInvalidStoredAppearanceFallsBackToDarkMode() {
        defaults.set("invalid_mode", forKey: AppConstants.appearanceKey)
        let vm = SettingsViewModel(userDefaults: defaults)
        XCTAssertEqual(vm.appearance, .dark)
    }

    func testChangingAppearancePreservesFitnessPreferences() {
        let vm = SettingsViewModel(userDefaults: defaults)
        vm.weeklyWorkoutGoal = 5
        vm.weightUnit = .pounds
        vm.appearance = .light

        let reloaded = SettingsViewModel(userDefaults: defaults)
        XCTAssertEqual(reloaded.appearance, .light)
        XCTAssertEqual(reloaded.weeklyWorkoutGoal, 5)
        XCTAssertEqual(reloaded.weightUnit, .pounds)
    }
}
