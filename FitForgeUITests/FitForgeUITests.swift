import XCTest

final class FitForgeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFirstTimeSetupAddWorkoutAndNavigationFlow() throws {
        let app = XCUIApplication()
        app.launchEnvironment["FITFORGE_UI_TEST"] = "1"
        app.launchEnvironment["FITFORGE_UI_TEST_RESET"] = "1"
        app.launchEnvironment["FITFORGE_UI_TEST_ID"] = UUID().uuidString
        app.launch()

        // Wait for splash screen (~2s) to transition to Security Setup
        let pinSetupButton = app.buttons["Set up 6-Digit PIN"]
        XCTAssertTrue(pinSetupButton.waitForExistence(timeout: 6.0))
        pinSetupButton.tap()

        // Create 6-digit PIN: 258049
        enterPIN("258049", in: app)
        // Confirm 6-digit PIN: 258049
        enterPIN("258049", in: app)

        // Save PIN & Unlock (or Continue if simulator has biometrics enrolled, then Skip)
        let saveButton = app.buttons["Save PIN & Unlock"]
        let continueButton = app.buttons["Continue"]
        if saveButton.waitForExistence(timeout: 2.0) {
            saveButton.tap()
        } else if continueButton.waitForExistence(timeout: 2.0) {
            continueButton.tap()
            let skipButton = app.buttons["Skip for Now"]
            if skipButton.waitForExistence(timeout: 2.0) {
                skipButton.tap()
            }
        }

        // Verify Dashboard loads
        let logButton = app.buttons["Log New Workout"]
        XCTAssertTrue(logButton.waitForExistence(timeout: 5.0))

        // Add a workout
        logButton.tap()
        let nameField = app.textFields["Exercise Name (e.g. Bench Press)"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3.0))
        nameField.tap()
        nameField.typeText("Barbell Squat")

        let saveWorkoutButton = app.navigationBars["Add Workout"].buttons["Save"]
        XCTAssertTrue(saveWorkoutButton.exists)
        saveWorkoutButton.tap()

        // Navigate to Workouts tab and verify recorded workout appears
        app.tabBars.buttons["Workouts"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Squat"].waitForExistence(timeout: 3.0))

        // Open Workout Detail
        app.staticTexts["Barbell Squat"].tap()
        XCTAssertTrue(app.navigationBars["Workout Details"].waitForExistence(timeout: 3.0))

        // Navigate to Progress tab
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 3.0))

        // Navigate to Settings tab and Lock App Now
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3.0))
        app.buttons["Lock App Now"].tap()

        XCTAssertTrue(app.staticTexts["Logbook Locked"].waitForExistence(timeout: 3.0))
    }

    private func enterPIN(_ pin: String, in app: XCUIApplication) {
        for ch in pin {
            let key = app.buttons["Digit \(ch)"]
            XCTAssertTrue(key.waitForExistence(timeout: 2.0))
            key.tap()
        }
    }
}
