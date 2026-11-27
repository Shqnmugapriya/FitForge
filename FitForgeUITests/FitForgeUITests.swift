import XCTest

final class FitForgeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testV13ProgressAndExerciseAnalyticsFlow() throws {
        let app = XCUIApplication()
        app.launchEnvironment["FITFORGE_UI_TEST"] = "1"
        app.launchEnvironment["FITFORGE_UI_TEST_RESET"] = "1"
        app.launchEnvironment["FITFORGE_UI_TEST_ID"] = UUID().uuidString
        app.launch()

        // Complete first-time PIN setup
        let pinSetupButton = app.buttons["Set up 6-Digit PIN"]
        XCTAssertTrue(pinSetupButton.waitForExistence(timeout: 6.0))
        pinSetupButton.tap()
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

        // 10. Empty Progress state
        XCTAssertTrue(app.tabBars.buttons["Progress"].waitForExistence(timeout: 5.0))
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.staticTexts["No Completed Workouts in Week"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "10_EmptyProgressState")

        // Add multiple workouts across strength + cardio + multiple muscle groups via Workouts tab
        app.tabBars.buttons["Workouts"].tap()
        XCTAssertTrue(app.navigationBars["Workouts"].waitForExistence(timeout: 3.0))

        addWorkout(name: "Bench Press", muscleGroup: nil, weight: "70", in: app)
        addWorkout(name: "Bench Press", muscleGroup: nil, weight: "80", in: app)
        addWorkout(name: "Lat Pulldown", muscleGroup: "Back", weight: "55", in: app)
        addWorkout(name: "Interval Run", muscleGroup: "Cardio", weight: "0", in: app)

        // Open Progress and verify populated redesigned Progress + Charts + Muscle Distribution
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.staticTexts["Training Insights"].waitForExistence(timeout: 3.0))
        attachScreenshot(named: "01_RedesignedProgress")
        attachScreenshot(named: "02_ActivityChart")

        // Switch Training Insights metric to Volume
        app.buttons["Volume"].tap()
        XCTAssertTrue(app.staticTexts["Training Insights"].exists)
        attachScreenshot(named: "03_VolumeChart")

        // Switch Training Insights metric to Duration
        app.buttons["Duration"].tap()
        XCTAssertTrue(app.staticTexts["Training Insights"].exists)
        attachScreenshot(named: "04_DurationChart")

        // Scroll slightly to capture Multiple Muscle Group Distribution clearly
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Muscle Distribution"].waitForExistence(timeout: 2.0))
        attachScreenshot(named: "05_MuscleGroupDistribution")

        // Navigate to Exercise Breakdown (All Exercises)
        let viewAllExercises = app.buttons["View All"]
        XCTAssertTrue(viewAllExercises.waitForExistence(timeout: 3.0))
        viewAllExercises.tap()
        XCTAssertTrue(app.navigationBars["Exercise Breakdown"].waitForExistence(timeout: 3.0))
        XCTAssertFalse(app.tabBars.buttons["Dashboard"].exists)
        attachScreenshot(named: "06_AllExercisesAnalytics")

        // Open Individual Strength Exercise Performance (Bench Press)
        app.staticTexts["Bench Press"].tap()
        XCTAssertTrue(app.navigationBars["Exercise Analytics"].waitForExistence(timeout: 3.0))
        XCTAssertTrue(app.staticTexts["Heaviest Weight"].exists)
        attachScreenshot(named: "07_StrengthExercisePerformance")

        // Scroll down to Exercise History
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Exercise History"].waitForExistence(timeout: 2.0))
        attachScreenshot(named: "09_ExerciseWorkoutHistory")

        // Navigate back to Exercise Breakdown and open Cardio Exercise (Interval Run)
        app.navigationBars["Exercise Analytics"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Exercise Breakdown"].waitForExistence(timeout: 3.0))
        app.staticTexts["Interval Run"].tap()
        XCTAssertTrue(app.navigationBars["Exercise Analytics"].waitForExistence(timeout: 3.0))
        XCTAssertTrue(app.staticTexts["Avg Duration"].exists)
        XCTAssertFalse(app.staticTexts["Heaviest Weight"].exists)
        attachScreenshot(named: "08_CardioExercisePerformance")

        // Navigate back twice and verify tab bar is restored
        app.navigationBars["Exercise Analytics"].buttons.element(boundBy: 0).tap()
        app.navigationBars["Exercise Breakdown"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.tabBars.buttons["Dashboard"].waitForExistence(timeout: 3.0))

        // Verify Dashboard & Settings lock flow still work cleanly
        app.tabBars.buttons["Dashboard"].tap()
        XCTAssertTrue(app.staticTexts["Weekly Goal"].waitForExistence(timeout: 3.0))

        app.tabBars.buttons["Settings"].tap()
        app.buttons["Lock App Now"].tap()
        XCTAssertTrue(app.staticTexts["Unlock FitForge"].waitForExistence(timeout: 3.0))
        enterPIN("258049", in: app)
        XCTAssertTrue(app.tabBars.buttons["Dashboard"].waitForExistence(timeout: 4.0))
    }

    private func addWorkout(
        name: String,
        muscleGroup: String?,
        weight: String,
        in app: XCUIApplication
    ) {
        // The Add Workout button is in the toolbar with accessibilityLabel "Add Workout"
        let addBtn = app.buttons["Add Workout"].firstMatch
        XCTAssertTrue(addBtn.waitForExistence(timeout: 5.0))
        addBtn.tap()

        let nameField = app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS 'Bench Press' OR placeholderValue CONTAINS 'Recovery'")).firstMatch
        XCTAssertTrue(nameField.waitForExistence(timeout: 5.0))
        nameField.tap()
        nameField.typeText(name)

        if let muscleGroup {
            let groupButton = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Muscle Group'")).firstMatch
            if groupButton.exists {
                groupButton.tap()
                let option = app.buttons[muscleGroup]
                if option.waitForExistence(timeout: 2.0) {
                    option.tap()
                }
            }
        }

        let weightField = app.textFields["e.g. 60.0"]
        if weightField.exists {
            weightField.tap()
            weightField.typeText(weight)
        }

        if app.buttons["Done"].exists {
            app.buttons["Done"].tap()
        }

        app.buttons["Save"].firstMatch.tap()
        // Allow sheet dismissal animation before asserting navigation bar
        XCTAssertTrue(app.navigationBars["Workouts"].waitForExistence(timeout: 8.0))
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
