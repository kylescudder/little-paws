import XCTest

@MainActor final class MainMenuTests: XCTestCase {
    func testCreditsShowAllEightCatsAndTheirPhotos() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launch()
        let credits = app.buttons["Credits"]
        guard credits.waitForExistence(timeout: 5) else { return XCTFail("Expected Credits on the main menu") }
        capture("menu-with-credits")
        credits.tap()
        let names = ["Ollie", "Freddie", "Eddie", "Echo", "Snips", "Duffy", "Charlie", "Sal"]
        let window = app.windows.firstMatch.frame
        for name in names {
            let photo = app.buttons["Photo of \(name)"]
            XCTAssertTrue(photo.isHittable, name)
            XCTAssertTrue(window.contains(photo.frame), name)
        }
        capture("cat-credits")
        app.buttons["Photo of Freddie"].tap()
        XCTAssertTrue(app.images["Photo of Freddie"].waitForExistence(timeout: 3))
        capture("freddie-photo")
        for name in names.dropFirst(2) + ["Ollie"] {
            app.buttons["Next cat"].tap()
            XCTAssertTrue(app.images["Photo of \(name)"].exists, name)
        }
        app.buttons["Previous cat"].tap()
        XCTAssertTrue(app.images["Photo of Sal"].exists)
        app.buttons["Back to credits"].tap()
        app.buttons["Back to menu"].tap()
        XCTAssertEqual(app.buttons["enterCafe"].label, "Start")
    }

    func testReturningFromReviewKeepsTheReportUntilNextDay() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-weather-review"]
        app.launchIntoCafe()
        XCTAssertTrue(app.buttons["nextDay"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "Main menu").count, 1)
        app.buttons["Main menu"].tap()
        let enter = app.buttons["enterCafe"]
        XCTAssertEqual(enter.value as? String, "Day 1 · Little Paws")
        enter.tap()
        XCTAssertTrue(app.staticTexts["A lovely little day"].waitForExistence(timeout: 5))
        capture("continued-report")
        app.buttons["nextDay"].tap()
        app.buttons["Main menu"].tap()
        XCTAssertEqual(enter.value as? String, "Day 2 · Little Paws")
        capture("second-day-menu")
    }

    func testReadingTheGuideDoesNotStartACafe() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launch()
        let help = app.buttons["How to play"]
        guard help.waitForExistence(timeout: 5) else { return XCTFail("Expected How to play") }
        help.tap()
        XCTAssertTrue(app.buttons["Back to menu"].waitForExistence(timeout: 5))
        capture("how-to-play")
        app.buttons["Back to menu"].tap()
        XCTAssertEqual(app.buttons["enterCafe"].label, "Start")
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        XCTAssertEqual(app.buttons["enterCafe"].label, "Start")
    }

    func testFirstVisitAndReturnDuringService() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launch()
        let enter = app.buttons["enterCafe"]
        guard enter.waitForExistence(timeout: 8) else { return XCTFail("Expected the main menu") }
        XCTAssertEqual(enter.label, "Start")
        XCTAssertFalse(app.otherElements["cafeFloor"].exists)
        capture("first-visit")

        enter.tap()
        app.buttons["openCafe"].tap()
        XCTAssertTrue(app.buttons["Pause service"].waitForExistence(timeout: 5))
        app.buttons["Main menu"].tap()
        XCTAssertTrue(enter.waitForExistence(timeout: 5))
        XCTAssertEqual(enter.label, "Continue")
        XCTAssertFalse(app.otherElements["cafeFloor"].exists)
        capture("return-during-service")
        enter.tap()
        XCTAssertTrue(app.buttons["Resume service"].waitForExistence(timeout: 5))

        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        XCTAssertTrue(enter.waitForExistence(timeout: 8))
        XCTAssertEqual(enter.label, "Continue")
        enter.tap()
        XCTAssertTrue(app.buttons["Resume service"].waitForExistence(timeout: 5))
        capture("continued-paused-service")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

extension XCUIApplication {
    func launchIntoCafe() {
        launch()
        buttons["enterCafe"].tap()
    }
}
