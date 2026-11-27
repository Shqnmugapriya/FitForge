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

        // 1. Security Setup
        let pinSetupButton = app.buttons["Set up 6-Digit PIN"]
        XCTAssertTrue(pinSetupButton.waitForExistence(timeout: 6.0))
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

        // 2. Dashboard — Empty State (single-screen compact overview)
        XCTAssertTrue(app.staticTexts["Weekly Goal"].waitForExistence(timeout: 5.0))
        XCTAssertTrue(app.staticTexts["Today's Workout"].exists)
        XCTAssertTrue(app.staticTexts["Recent Activity"].exists)
        attachScreenshot(named: "01_DashboardEmpty")

        // Check Progress — Empty State
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 3.0))

        // Navigate to Workouts tab and tap Add Workout in toolbar
        app.tabBars.buttons["Workouts"].tap()
        XCTAssertTrue(app.navigationBars["Workouts"].waitForExistence(timeout: 3.0))
        let addWorkoutToolbarButton = app.navigationBars["Workouts"].buttons["Add Workout"]
        XCTAssertTrue(addWorkoutToolbarButton.waitForExistence(timeout: 3.0))
        addWorkoutToolbarButton.tap()

        // 3. Add Workout Screen
        let nameField = app.textFields["e.g. Bench Press"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3.0))
        nameField.tap()
        nameField.typeText("Barbell Bench Press")

        let weightField = app.textFields["e.g. 60.0"]
        if weightField.exists {
            weightField.tap()
            weightField.typeText("100")
        }
        if app.buttons["Done"].exists {
            app.buttons["Done"].tap()
        }
        attachScreenshot(named: "05_AddWorkout")

        app.navigationBars["Add Workout"].buttons["Save"].tap()

        // 4. Workouts List (grouped by date)
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "03_Workouts")

        // 5. Workout Details (tab bar hidden, single Edit button)
        app.staticTexts["Barbell Bench Press"].tap()
        XCTAssertTrue(app.navigationBars["Workout Details"].waitForExistence(timeout: 3.0))
        XCTAssertFalse(app.tabBars.buttons["Progress"].exists)
        attachScreenshot(named: "04_WorkoutDetails")

        // 6. Edit Workout
        app.navigationBars["Workout Details"].buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit Workout"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "06_EditWorkout")
        app.navigationBars["Edit Workout"].buttons["Cancel"].tap()

        // Navigate back from Workout Details and verify tab bar restored
        app.navigationBars["Workout Details"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.tabBars.buttons["Dashboard"].waitForExistence(timeout: 3.0))

        // 7. Dashboard — Populated State
        app.tabBars.buttons["Dashboard"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "02_DashboardPopulated")

        // 8. Progress — Populated Charts (top & bottom)
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.staticTexts["Weekly Workout Activity"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "07a_ProgressTop")
        app.swipeUp()
        app.swipeUp()
        attachScreenshot(named: "07b_ProgressBottom")

        // 9. Settings & Security Settings
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "08_Settings")

        app.staticTexts["Security & App Lock"].tap()
        XCTAssertTrue(app.navigationBars["Security Settings"].waitForExistence(timeout: 3.0))
        XCTAssertFalse(app.tabBars.buttons["Dashboard"].exists)
        attachScreenshot(named: "09_SecuritySettings")

        // 10. PIN Lock
        app.buttons["Lock FitForge Now"].tap()
        XCTAssertTrue(app.staticTexts["Unlock FitForge"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "10_PinLock")

        // Unlock with PIN and switch to Pattern Lock
        enterPIN("258049", in: app)
        XCTAssertTrue(app.tabBars.buttons["Settings"].waitForExistence(timeout: 4.0))
        app.tabBars.buttons["Settings"].tap()
        app.staticTexts["Security & App Lock"].tap()
        XCTAssertTrue(app.buttons["Switch to 3×3 Pattern Lock"].waitForExistence(timeout: 3.0))
        app.buttons["Switch to 3×3 Pattern Lock"].tap()

        enterPIN("258049", in: app)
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
        attachScreenshot(named: "11_PatternLock")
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
