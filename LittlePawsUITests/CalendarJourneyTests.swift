import XCTest

@MainActor final class CalendarJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Plan a Christmas special in winter, relaunch in spring mid-service, and replay it from the album.
    func testChristmasPlanSurvivesRelaunchAndBecomesAReplayableKeepsake() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-season-winter", "-weather-snow"]
        app.launchIntoCafe()
        let skip = app.buttons["Skip tutorial"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        let calendar = app.buttons["tabCalendar"]
        XCTAssertTrue(calendar.waitForExistence(timeout: 5))
        calendar.tap()
        XCTAssertTrue(app.buttons["invite-books"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["invite-books"].label.contains("Day 2"), app.buttons["invite-books"].label)
        XCTAssertTrue(app.buttons["invite-christmas"].label.contains("Today"), app.buttons["invite-christmas"].label)
        app.buttons["specialMenu"].tap()
        app.buttons["Cloud latte"].firstMatch.tap()
        XCTAssertTrue(app.buttons["specialMenu"].label.contains("Holly & spice · Cloud latte"), app.buttons["specialMenu"].label)
        XCTAssertEqual(app.switches["partyDecor"].value as? String, "1")
        capture("01-christmas-plan")
        app.buttons["hostToday"].tap()
        XCTAssertTrue(app.buttons["cancelBooking"].waitForExistence(timeout: 3))
        app.buttons["Close panel"].tap()
        XCTAssertTrue(app.buttons["bookingStatus"].label.contains("Christmas café · today"))
        capture("02-garlands-before-opening")
        app.buttons["openCafe"].tap()
        XCTAssertTrue(app.buttons["bookingStatus"].waitForExistence(timeout: 3))
        app.terminate()

        // The calendar month changes while away. The plan, café day and paused service do not.
        app.launchArguments = ["-ui-testing", "-season-spring", "-reduce-motion-fixture"]
        app.launchIntoCafe()
        let resume = app.buttons["Resume service"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["bookingStatus"].label.contains("Christmas café"))
        capture("03-spring-relaunch-paused")
        resume.tap()
        app.buttons["Service speed 1 times"].tap()
        app.buttons["Service speed 2 times"].tap()
        let arrived = NSPredicate(format: "label CONTAINS 'guests are here'")
        expectation(for: arrived, evaluatedWith: app.buttons["bookingStatus"])
        waitForExpectations(timeout: 40)
        capture("04-guests-during-service")
        let story = app.staticTexts["celebration-christmas"]
        XCTAssertTrue(story.waitForExistence(timeout: 100))
        XCTAssertTrue(story.label.contains("Cloud latte"), story.label)
        XCTAssertTrue(story.label.contains("Keepsake: Bunting"), story.label)
        capture("05-christmas-keepsake-story")
        let next = app.buttons["nextDay"]
        if !next.isHittable { app.scrollViews.firstMatch.swipeUp() }
        next.tap()
        XCTAssertFalse(app.buttons["bookingStatus"].waitForExistence(timeout: 2))

        calendar.tap()
        app.buttons["album"].tap()
        XCTAssertTrue(app.buttons["invite-christmas"].waitForExistence(timeout: 3))
        capture("06-keepsake-album")
        app.buttons["invite-christmas"].tap()
        XCTAssertTrue(app.buttons["hostToday"].label.contains("Replay"), app.buttons["hostToday"].label)
        app.buttons["hostToday"].tap()
        app.buttons["cancelBooking"].tap()
        XCTAssertTrue(app.buttons["hostToday"].waitForExistence(timeout: 3))
    }
}
