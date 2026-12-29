import XCTest

@MainActor final class PlanningJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testPlanRestockAndReadTheEveningAccounts() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launchIntoCafe()
        app.buttons["Skip tutorial"].tap()
        app.buttons["tabPantry"].tap()
        app.buttons["Forecast"].tap()
        let summary = app.staticTexts["servicePrediction"]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(summary.label.contains("46"))
        capture("01-first-forecast")
        app.buttons["notice-Lunch"].tap()
        let buy = app.buttons["stockSuggestion"]
        XCTAssertTrue(buy.waitForExistence(timeout: 5))
        app.scrollViews.firstMatch.swipeDown()
        XCTAssertTrue(buy.isHittable)
        capture("02-notice-stock")
        buy.tap()
        XCTAssertFalse(buy.exists)
        XCTAssertTrue(summary.label.contains("52"))
        app.buttons["Kitchen"].tap()
        app.buttons["upgrade-fridge"].tap()
        XCTAssertTrue(app.staticTexts["Fitted"].exists)
        capture("03-kitchen")
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        app.buttons["tabPantry"].tap()
        app.buttons["Forecast"].tap()
        XCTAssertTrue(summary.label.contains("52"))
        app.buttons["openCafe"].tap()
        app.buttons["Service speed 1 times"].tap()
        app.buttons["Service speed 2 times"].tap()
        XCTAssertTrue(app.buttons["nextDay"].waitForExistence(timeout: 105))
        XCTAssertTrue(app.staticTexts["Day 1 · 52 happy visits"].exists)
        capture("04-evening")
        app.buttons["Reviews"].tap()
        XCTAssertTrue(app.staticTexts["Guest book"].exists)
        capture("05-reviews")
        app.buttons["Week"].tap()
        XCTAssertTrue(app.staticTexts["weekBalance"].exists)
        capture("06-week")
        XCTAssertTrue(app.buttons["nextDay"].isHittable)
        app.buttons["nextDay"].tap()
        app.buttons["tabPantry"].tap()
        app.buttons["Forecast"].tap()
        XCTAssertTrue(app.buttons["stockSuggestion"].isHittable)
        capture("07-next-morning")
    }

    func testLessonUsesOneTrainingPointAndPersists() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launchIntoCafe()
        app.buttons["tabCats"].tap()
        app.buttons["Train · 45"].firstMatch.tap()
        app.buttons["Lessons · 1 available"].firstMatch.tap()
        app.buttons["Learn Drinks 1 with Ollie"].tap()
        XCTAssertFalse(app.buttons["Learn Drinks 2 with Ollie"].isEnabled)
        XCTAssertTrue(app.staticTexts["855"].exists)
        capture("08-lessons")
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        app.buttons["tabCats"].tap()
        app.buttons["Lessons · 0 available"].firstMatch.tap()
        XCTAssertFalse(app.buttons["Learn Drinks 2 with Ollie"].isEnabled)
    }
}

@MainActor final class ManagerForecastJourneyTests: XCTestCase {
    /// A tap that also has to scroll can land before the panel settles, and a flick can carry a short
    /// panel past the control. Drag only the distance needed until all of it shows.
    private func bringIntoPanel(_ element: XCUIElement, _ app: XCUIApplication) {
        let panel = app.scrollViews.firstMatch
        for _ in 0..<6 where !panel.frame.contains(element.frame) {
            let limit = panel.frame.height * 0.6
            let distance = min(max(panel.frame.midY - element.frame.midY, -limit), limit)
            let start = panel.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: distance < 0 ? 0.8 : 0.2))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)),
                        withVelocity: .slow, thenHoldForDuration: 0.3)
        }
    }

    func testDelegateLocalOrdersForTodaysNotice() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launchIntoCafe()
        app.buttons["tabPantry"].tap()
        app.buttons["Forecast"].tap()
        app.buttons["notice-Lunch"].tap()
        app.buttons["tabManager"].tap()
        app.buttons["manager-train-ollie"].tap()
        app.buttons["promote-ollie"].tap()
        let forecast = app.switches["managerForecast"].firstMatch
        XCTAssertTrue(forecast.waitForExistence(timeout: 5))
        bringIntoPanel(forecast, app)
        guard forecast.wait(for: \.isHittable, toEqual: true, timeout: 5) else {
            return XCTFail("Forecast switch was not reachable after promotion")
        }
        forecast.tap()
        let explanation = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The co-op fills'")).firstMatch
        guard explanation.waitForExistence(timeout: 5) else {
            return XCTFail("The manager did not switch from stock targets to forecast ordering")
        }
        XCTAssertEqual(forecast.value as? String, "1")
        // 900 − 24 notice − 45 lesson − 60 promotion = 771. The forecast order,
        // which counts regulars and pairings, costs 18 and isn't repeated.
        let checklist = app.buttons["managerChecklist"]
        bringIntoPanel(checklist, app)
        checklist.tap()
        XCTAssertTrue(app.staticTexts["753"].waitForExistence(timeout: 5))
        checklist.tap()
        XCTAssertTrue(app.staticTexts["753"].exists)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "09-manager-forecast"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["tabPantry"].tap()
        app.buttons["Forecast"].tap()
        XCTAssertFalse(app.buttons["stockSuggestion"].exists)
        XCTAssertTrue(app.staticTexts["servicePrediction"].label.contains("52"))
    }
}
