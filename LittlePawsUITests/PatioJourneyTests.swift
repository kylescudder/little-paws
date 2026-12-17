import XCTest

/// Outdoor dining as a player meets it: guests at patio tables in the room and the street view,
/// sitting inside on rainy days, and the evening review and journal. Runs on the UI test save only.
@MainActor final class PatioJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }
    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-patio-fixture"] + arguments
        app.launchIntoCafe()
        XCTAssertTrue(app.otherElements["cafeFloor"].waitForExistence(timeout: 10))
        return app
    }
    /// The patio sits in front of the café, below the door.
    private func showPatio(_ app: XCUIApplication) {
        app.otherElements["cafeFloor"].swipeUp()
    }

    func testOutsidePanelExplainsOutdoorDining() {
        let app = launch(["-season-summer", "-weather-clear"])
        let skip = app.buttons["Skip tutorial"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("0 of 2 patio tables in use"), "Nobody sits out before opening")
        app.buttons["tabDecorate"].tap()
        app.buttons["Outside"].tap()
        XCTAssertTrue(element(app, "streetView").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "patioSummary").label.contains("4 seats outside"))
        XCTAssertTrue(element(app, "patioDiningHint").exists)
        XCTAssertFalse((element(app, "streetView").value as? String ?? "").contains("guests"))
        capture("patio-outside-panel-morning")
    }

    func testGuestsSitAtPatioTablesOnADryAfternoon() {
        let app = launch(["-season-summer", "-weather-clear", "-reading-afternoon"])
        let floor = app.otherElements["cafeFloor"]
        XCTAssertTrue(floor.label.contains("2 of 2 patio tables in use"), floor.label)
        XCTAssertTrue(app.buttons["Resume service"].exists)
        showPatio(app)
        capture("patio-guests-paused")
        let paused = XCUIScreen.main.screenshot().image.pngData()
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertEqual(paused, XCUIScreen.main.screenshot().image.pngData(), "Paused service freezes the scene")
        app.buttons["Resume service"].tap()
        capture("patio-guests-first-frame")
        Thread.sleep(forTimeInterval: 1.6)
        capture("patio-guests-later-frame")
        for frame in 0..<8 {
            capture(String(format: "patio-guests-sequence-%02d", frame))
            Thread.sleep(forTimeInterval: 0.25)
        }

        app.buttons["photoMode"].tap()
        XCTAssertTrue(app.buttons["takePhoto"].waitForExistence(timeout: 5))
        app.buttons["Outside"].tap()
        let street = element(app, "streetView")
        XCTAssertTrue(street.waitForExistence(timeout: 5))
        XCTAssertTrue((street.value as? String ?? "").contains("guests at 2 patio tables"), street.value as? String ?? "")
        app.buttons["Hide controls"].tap()
        capture("patio-guests-street-front")
    }

    func testReduceMotionKeepsPatioGuestsStill() {
        let app = launch(["-season-spring", "-weather-windy", "-reading-afternoon", "-reduce-motion-fixture"])
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("2 of 2 patio tables in use"))
        showPatio(app)
        app.buttons["Resume service"].tap()
        capture("patio-guests-reduce-motion")
    }

    func testRainyDayGuestsSitInsideAndTheReviewSaysSo() {
        let app = launch(["-season-autumn", "-weather-rain", "-patio-late-service"])
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("0 of 2 patio tables in use"), "Rain keeps the patio empty")
        showPatio(app)
        capture("patio-empty-in-the-rain")
        let note = element(app, "patioReviewNote")
        XCTAssertTrue(note.waitForExistence(timeout: 20))
        XCTAssertTrue(note.label.contains("found a cosy seat indoors"), note.label)
        capture("patio-rainy-review")
        app.buttons["nextDay"].tap()
        app.buttons["tabJournal"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'cosy seat indoors instead'")).firstMatch.waitForExistence(timeout: 5))
        capture("patio-rainy-journal")
    }

    func testDryDayReviewAndJournalMentionPatioGuests() {
        let app = launch(["-season-summer", "-weather-clear", "-patio-late-service"])
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("2 of 2 patio tables in use"))
        let note = element(app, "patioReviewNote")
        XCTAssertTrue(note.waitForExistence(timeout: 20))
        XCTAssertTrue(note.label.contains("at your patio tables"), note.label)
        capture("patio-sunny-review")
        app.buttons["nextDay"].tap()
        app.buttons["tabJournal"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'out to the patio'")).firstMatch.waitForExistence(timeout: 5))
        capture("patio-sunny-journal")
    }
}
