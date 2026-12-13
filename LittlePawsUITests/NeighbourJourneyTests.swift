import XCTest

@MainActor final class NeighbourJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    func testBirthdayVisitAndScrapbookReplySurviveContinue() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-neighbour-visit", "-reduce-motion-fixture"]
        app.launchIntoCafe()
        let floor = app.otherElements["cafeFloor"]
        XCTAssertTrue(floor.waitForExistence(timeout: 8))
        XCTAssertTrue(floor.label.contains("Hazel, Dot & Fig"))
        XCTAssertTrue(app.buttons["Resume service"].exists)
        capture("birthday-visitors")
        let birthday = app.buttons["Happy birthday, Hazel!"]
        XCTAssertTrue(birthday.exists)
        birthday.tap()
        XCTAssertTrue(app.buttons["Pin up notes"].waitForExistence(timeout: 4))
        capture("hazels-question")
        app.buttons["Sign a birthday card"].tap()
        app.buttons["Pin up notes"].tap()
        XCTAssertTrue(app.staticTexts["We chose “Pin up notes” for Hazel."].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Mark the lights"].exists)
        app.buttons["friend-otters"].tap()
        XCTAssertTrue(app.staticTexts["Otters · sweethearts"].waitForExistence(timeout: 4))
        capture("shared-cake")
        app.buttons["Close scrapbook"].tap()
        XCTAssertTrue(app.buttons["Resume service"].exists)
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        app.buttons["tabJournal"].tap()
        app.buttons["friendshipScrapbook"].tap()
        XCTAssertTrue(app.staticTexts["Card ready for the next birthday visit"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["We chose “Pin up notes” for Hazel."].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Pin up notes"].exists)
        capture("reply-after-continue")
    }
}

extension NeighbourJourneyTests {
    func testFirstDayGuestOpensFromTheRoomAndAClosedCafeIsPreviewOnly() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launchIntoCafe()
        app.buttons["Skip tutorial"].tap()
        app.buttons["tabJournal"].tap()
        app.buttons["friendshipScrapbook"].tap()
        app.buttons["friend-pippin"].tap()
        XCTAssertTrue(app.staticTexts["Open The Reading Nook to meet Pippin."].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Sail on"].exists)
        XCTAssertFalse(app.buttons["Sign a birthday card"].exists)
        capture("unopened-reading-nook")
        app.buttons["Close scrapbook"].tap()
        app.buttons["openCafe"].tap()
        app.buttons["Service speed 1 times"].tap()
        app.buttons["Service speed 2 times"].tap()
        let floor = app.otherElements["cafeFloor"]
        let arrival = expectation(for: NSPredicate(format: "label CONTAINS 'Hazel, Basil'"), evaluatedWith: floor)
        wait(for: [arrival], timeout: 22)
        capture("first-day-tea")
        let frame = floor.frame
        let scale = frame.height / 310
        let raise = max(0, frame.height / 2 + 145 * scale - frame.height + 72)
        // Basil takes the back right table in the starting layout.
        floor.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
            dx: frame.width / 2 + 22 * scale, dy: frame.height / 2 + 12 * scale - raise
        )).tap()
        XCTAssertTrue(app.staticTexts["Badger · retired conductor"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["At the table · Garden tea"].exists)
        XCTAssertFalse(app.buttons["Tea time"].exists)
        capture("basils-first-visit")
        app.buttons["Close scrapbook"].tap()
        XCTAssertTrue(app.buttons["Pause service"].exists)
        XCTAssertTrue(app.buttons["Service speed 4 times"].exists)
    }
}

extension NeighbourJourneyTests {
    func testHazelsMapLeadsToAStoredKeepsakeAndANewSeat() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-neighbour-keepsake"]
        app.launchIntoCafe()
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("Hazel, Basil"))
        capture("hazel-returns")
        app.buttons["tabJournal"].tap()
        app.buttons["friendshipScrapbook"].tap()
        XCTAssertTrue(app.staticTexts["Favourite seat · Front left"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Gallery trio · Noticeboard"].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'lost mittens'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Pin up notes"].exists)
        capture("hazels-keepsake")
    }
}
