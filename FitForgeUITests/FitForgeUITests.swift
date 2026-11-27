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

        // 1. Splash Screen (captured immediately while 2s splash is visible)
        let splashElement = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Forge Your Strength'")
        ).firstMatch
        if splashElement.waitForExistence(timeout: 1.5) {
            attachScreenshot(named: "01_SplashScreen")
        } else {
            attachScreenshot(named: "01_SplashScreen")
        }

        // 2. Security Setup
        let pinSetupButton = app.buttons["Set up 6-Digit PIN"]
        XCTAssertTrue(pinSetupButton.waitForExistence(timeout: 6.0))
        attachScreenshot(named: "02_SecuritySetup")
        pinSetupButton.tap()

        // Create & confirm 6-digit PIN: 258049
        enterPIN("258049", in: app)
        enterPIN("258049", in: app)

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

        // 3. Dashboard — Empty State
        let logButton = app.buttons["Log New Workout"]
        XCTAssertTrue(logButton.waitForExistence(timeout: 5.0))
        attachScreenshot(named: "05_DashboardEmpty")

        // Check Progress — Empty State first
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 3.0))
        XCTAssertTrue(app.staticTexts["Your Progress"].exists)
        attachScreenshot(named: "11_ProgressEmpty")

        // Return to Dashboard and Add Workout
        app.tabBars.buttons["Dashboard"].tap()
        XCTAssertTrue(logButton.waitForExistence(timeout: 3.0))
        logButton.tap()

        // 4. Add Workout Screen
        let nameField = app.textFields["e.g. Bench Press"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3.0))
        nameField.tap()
        nameField.typeText("Barbell Bench Press")

        let weightField = app.textFields["e.g. 60.0"]
        if weightField.exists {
            weightField.tap()
            weightField.typeText("100")
        }
        // Dismiss keyboard cleanly via Done toolbar button
        if app.buttons["Done"].exists {
            app.buttons["Done"].tap()
        }
        attachScreenshot(named: "08_AddWorkout")

        let saveWorkoutButton = app.navigationBars["Add Workout"].buttons["Save"]
        XCTAssertTrue(saveWorkoutButton.exists)
        saveWorkoutButton.tap()

        // 5. Dashboard — Populated State (top & bottom scroll)
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "06a_DashboardPopulatedTop")
        app.swipeUp()
        attachScreenshot(named: "06b_DashboardPopulatedBottom")

        // 6. Workout List
        app.tabBars.buttons["Workouts"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "07_WorkoutList")

        // 7. Workout Details (verifying tab bar hidden + single Edit button)
        app.staticTexts["Barbell Bench Press"].tap()
        XCTAssertTrue(app.navigationBars["Workout Details"].waitForExistence(timeout: 3.0))
        XCTAssertFalse(app.tabBars.buttons["Progress"].exists)
        attachScreenshot(named: "10a_WorkoutDetailsTop")
        app.swipeUp()
        attachScreenshot(named: "10b_WorkoutDetailsBottom")

        // 8. Edit Workout
        app.navigationBars["Workout Details"].buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit Workout"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "09_EditWorkout")
        app.navigationBars["Edit Workout"].buttons["Cancel"].tap()

        // Navigate back from Workout Details and verify tab bar is restored
        app.navigationBars["Workout Details"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.tabBars.buttons["Progress"].waitForExistence(timeout: 3.0))

        // 9. Progress — Populated Charts (top & bottom scroll)
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.staticTexts["Weekly Workout Frequency"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "12a_ProgressChartsTop")
        app.swipeUp()
        app.swipeUp()
        attachScreenshot(named: "12b_ProgressChartsBottom")

        // 10. Settings & Security Settings
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "13_Settings")

        app.staticTexts["Security & App Lock"].tap()
        XCTAssertTrue(app.navigationBars["Security Settings"].waitForExistence(timeout: 3.0))
        XCTAssertFalse(app.tabBars.buttons["Dashboard"].exists)
        attachScreenshot(named: "14_SecuritySettings")

        // 11. Lock App Now -> PIN Lock screen
        app.buttons["Lock FitForge Now"].tap()
        XCTAssertTrue(app.staticTexts["Unlock FitForge"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "03_PinLock")

        // Unlock with PIN again and switch to Pattern Lock to capture Pattern Lock screen
        enterPIN("258049", in: app)
        XCTAssertTrue(app.tabBars.buttons["Settings"].waitForExistence(timeout: 4.0))
        app.tabBars.buttons["Settings"].tap()
        app.staticTexts["Security & App Lock"].tap()
        XCTAssertTrue(app.buttons["Switch to 3×3 Pattern Lock"].waitForExistence(timeout: 3.0))
        app.buttons["Switch to 3×3 Pattern Lock"].tap()

        // Verify current PIN 258049
        enterPIN("258049", in: app)
        // Enter & confirm new pattern via accessible Tap Mode
        let tapModeButton = app.buttons["Switch to accessible tap pattern mode"]
        XCTAssertTrue(tapModeButton.waitForExistence(timeout: 3.0))
        tapModeButton.tap()
        for dot in [1, 2, 3, 6, 9] {
            app.buttons["Pattern dot \(dot)"].tap()
        }
        app.buttons["Submit"].tap()

        let tapModeConfirm = app.buttons["Switch to accessible tap pattern mode"]
        if tapModeConfirm.waitForExistence(timeout: 2.0) {
            tapModeConfirm.tap()
        }
        for dot in [1, 2, 3, 6, 9] {
            app.buttons["Pattern dot \(dot)"].tap()
        }
        app.buttons["Submit"].tap()

        XCTAssertTrue(app.buttons["Lock FitForge Now"].waitForExistence(timeout: 3.0))
        app.buttons["Lock FitForge Now"].tap()
        XCTAssertTrue(app.staticTexts["Unlock FitForge"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "04_PatternLock")
    }

    private func enterPIN(_ pin: String, in app: XCUIApplication) {
        for ch in pin {
            let key = app.buttons["Digit \(ch)"]
            XCTAssertTrue(key.waitForExistence(timeout: 2.0))
            key.tap()
        }
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
