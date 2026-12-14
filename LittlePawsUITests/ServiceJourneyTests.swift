import XCTest

@MainActor final class ServiceJourneyTests: XCTestCase {
    private func launch(reduced: Bool = false, weather: String = "rain", fixtures: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-season-autumn", "-weather-\(weather)"] + fixtures
        if reduced { app.launchArguments.append("-reduce-motion-fixture") }
        app.launchIntoCafe()
        app.buttons["Skip tutorial"].tap()
        app.buttons["openCafe"].tap()
        return app
    }

    private func waitFor(_ description: String, on floor: XCUIElement, timeout: TimeInterval = 12) {
        let change = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value CONTAINS %@", description), object: floor)
        XCTAssertEqual(XCTWaiter.wait(for: [change], timeout: timeout), .completed, "Expected \(description), got \(floor.value ?? "")")
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    // Entering lasts a few ticks, shorter than two CI snapshots. The slow clock outlasts the gap.
    func testPauseAndContinueARainyService() throws {
        let app = launch(fixtures: ["-slow-service-clock"])
        let floor = app.otherElements["cafeFloor"]
        waitFor("Pair entering", on: floor, timeout: 90)
        capture("01-arrival")
        waitFor("Pair ordering · Garden tea", on: floor, timeout: 60)
        app.buttons["Pause service"].tap()
        XCTAssertTrue(app.buttons["Resume service"].waitForExistence(timeout: 5))
        let description = try XCTUnwrap(floor.value as? String)
        XCTAssertTrue(description.contains("Garden tea"))
        XCTAssertTrue(app.staticTexts["918"].exists)
        capture("02-tea-paused")
        let paused = XCUIScreen.main.screenshot().pngRepresentation
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertEqual(XCUIScreen.main.screenshot().pngRepresentation, paused)
        app.terminate()
        app.launchArguments = ["-ui-testing", "-season-autumn", "-slow-service-clock"]
        app.launchIntoCafe()
        XCTAssertTrue(app.buttons["Resume service"].waitForExistence(timeout: 5))
        XCTAssertEqual(floor.value as? String, description)
        XCTAssertTrue(app.staticTexts["918"].exists)
        capture("03-tea-restored")
        app.buttons["Resume service"].tap()
        waitFor("Pair eating", on: floor, timeout: 60)
        capture("04-tea-at-window")
        app.buttons["Service speed 1 times"].tap()
        app.buttons["Service speed 2 times"].tap()
        waitFor("Pawprint bun", on: floor, timeout: 60)
        capture("05-buns")
    }

    func testReducedMotionStillShowsRealOrders() {
        let app = launch(reduced: true)
        let floor = app.otherElements["cafeFloor"]
        waitFor("Pair ordering · Garden tea", on: floor, timeout: 18)
        XCTAssertTrue(app.staticTexts["918"].exists)
        capture("06-static-order")
        waitFor("Pair eating", on: floor)
        capture("07-static-tea")
    }

    // Collecting lasts 1.5 service ticks. A slow clock keeps it longer than a CI snapshot gap.
    func testDryDayGuestTakesACoffeeToGo() {
        let app = launch(weather: "clear", fixtures: ["-slow-service-clock"])
        let floor = app.otherElements["cafeFloor"]
        waitFor("Guest to go ordering", on: floor, timeout: 120)
        capture("08-to-go-order")
        waitFor("Guest to go collecting", on: floor, timeout: 30)
        capture("09-to-go-collected")
        waitFor("Guest to go leaving", on: floor, timeout: 30)
        capture("10-to-go-leaving")
    }

    func testPastriesWithoutASeatGoOutInPaperBags() {
        let app = launch(weather: "clear", fixtures: ["-takeaway-bakery-fixture", "-slow-service-clock"])
        let floor = app.otherElements["cafeFloor"]
        waitFor("to go ordering · Pawprint bun", on: floor, timeout: 90)
        waitFor("to go collecting · Pawprint bun", on: floor, timeout: 30)
        app.buttons["Pause service"].tap()
        XCTAssertTrue(app.buttons["Resume service"].waitForExistence(timeout: 5))
        capture("11-paper-bags")
    }
}
