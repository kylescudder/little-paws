import XCTest

@MainActor final class FurnitureActivityJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testDiscoverBuyPlaceAndStoreAPiano() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-weather-clear"]
        app.launchIntoCafe()
        let floor = app.otherElements["cafeFloor"]
        XCTAssertTrue(floor.waitForExistence(timeout: 10))
        if app.buttons["Skip tutorial"].exists { app.buttons["Skip tutorial"].tap() }
        app.buttons["tabDecorate"].tap()
        app.buttons["Ideas"].tap()
        let piano = app.buttons["idea-piano"]
        XCTAssertTrue(piano.waitForExistence(timeout: 5))
        capture("activity-ideas")
        piano.tap()
        let buy = app.buttons["Buy Upright piano"]
        for _ in 0..<6 where !buy.isHittable { app.scrollViews.firstMatch.swipeUp(velocity: .slow) }
        buy.tap()
        XCTAssertTrue(app.staticTexts["Placing Upright piano"].waitForExistence(timeout: 5))
        let frame = floor.frame
        let scale = max(frame.width / 500, frame.height / 310)
        func tap(_ c: Int, _ r: Int) {
            floor.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
                dx: (frame.width - 500*scale)/2 + Double(52+c*44)*scale,
                dy: (frame.height - 310*scale)/2 + Double(115+r*31)*scale)).tap()
        }
        tap(5,2)
        XCTAssertTrue(app.staticTexts["That spot is occupied. Store the existing piece first."].waitForExistence(timeout: 5))
        app.buttons["OK"].tap()
        tap(4,3)
        XCTAssertTrue(floor.label.contains("Piano recital"))
        capture("piano-ready")
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        XCTAssertTrue(floor.waitForExistence(timeout: 10))
        XCTAssertTrue(floor.label.contains("Piano recital"))
        app.buttons["tabDecorate"].tap()
        app.buttons["Store a piece"].tap()
        tap(4,3)
        XCTAssertFalse(floor.label.contains("Piano recital"))
    }

    func testRainyActivitiesShareThePausedCafe() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-weather-rain", "-activity-afternoon", "-reduce-motion-fixture"]
        app.launchIntoCafe()
        let floor = app.otherElements["cafeFloor"]
        XCTAssertTrue(floor.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Resume service"].exists)
        for activity in ["Book club", "Piano recital", "Board games", "Fireside chat", "Rain watching", "Pastry browsing", "Listening corner", "Neighbour request", "Freddie", "Outdoor dining"] {
            XCTAssertTrue(floor.label.contains(activity), activity)
        }
        capture("rainy-activities")
        app.buttons["Resume service"].tap()
        XCTAssertTrue(app.buttons["Pause service"].waitForExistence(timeout: 5))
        app.buttons["Pause service"].tap()
        XCTAssertTrue(floor.label.contains("Freddie"))
    }

    func testPlaceAndRestyleAnOutdoorTableByTheSteps() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-season-summer", "-weather-clear"]
        app.launchIntoCafe()
        let floor = app.otherElements["cafeFloor"]
        XCTAssertTrue(floor.waitForExistence(timeout: 10))
        if app.buttons["Skip tutorial"].exists { app.buttons["Skip tutorial"].tap() }
        app.buttons["tabDecorate"].tap()
        app.buttons["Ideas"].tap()
        let garden = app.buttons["idea-garden-table"]
        for _ in 0..<10 where !garden.isHittable { app.scrollViews.firstMatch.swipeUp(velocity: .slow) }
        garden.tap()
        let buy = app.buttons["Buy Garden table"]
        for _ in 0..<6 where !buy.isHittable { app.scrollViews.firstMatch.swipeUp(velocity: .slow) }
        buy.tap()
        XCTAssertTrue(app.staticTexts["Placing Garden table"].waitForExistence(timeout: 5))
        capture("garden-preview")
        let frame = floor.frame
        let scale = min(max(frame.width / 500, frame.height / 372), (frame.height - 144) / 292)
        let spot = floor.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: frame.width / 2 + 82*scale, dy: frame.height - 94 - 18*scale))
        spot.tap()
        XCTAssertTrue(floor.label.contains("10 seats"))
        XCTAssertTrue(floor.label.contains("Outdoor dining"))
        app.buttons["tabDecorate"].tap()
        app.buttons["restylePiece"].tap()
        spot.tap()
        XCTAssertTrue(app.staticTexts["Restyling Garden table"].waitForExistence(timeout: 5))
        app.buttons["Daisies parasol"].tap()
        XCTAssertEqual(app.staticTexts["dockLook"].label, "Daisies · Terracotta")
        capture("garden-restyled")
    }
}
