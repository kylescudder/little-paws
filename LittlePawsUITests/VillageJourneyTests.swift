import XCTest

@MainActor final class VillageJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func openMap(_ app: XCUIApplication) {
        app.buttons["tabPlaces"].tap()
        let link = app.buttons["openVillage"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()
        XCTAssertTrue(app.buttons["landmark-library"].waitForExistence(timeout: 5))
    }

    func testRestoreTheLibraryVisitAndFindItAfterContinue() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-village-fixture", "-reduce-motion-fixture"]
        app.launchIntoCafe()
        openMap(app)
        capture("village-map-before")
        app.buttons["landmark-library"].tap()
        let restore = app.buttons["restore-library"]
        XCTAssertTrue(restore.waitForExistence(timeout: 4))
        capture("library-request")
        restore.tap()
        let visit = app.buttons["visit-library"]
        XCTAssertTrue(visit.waitForExistence(timeout: 4))
        XCTAssertEqual(visit.label, "Read the first page")
        XCTAssertEqual(app.buttons["landmark-library"].value as? String, "Restored")
        visit.tap()
        XCTAssertTrue(app.staticTexts["moment-library"].waitForExistence(timeout: 4))
        capture("library-restored-and-visited")

        app.buttons["village-Post"].tap()
        let letter = app.staticTexts["letterBody"]
        XCTAssertTrue(letter.waitForExistence(timeout: 4))
        XCTAssertTrue(letter.label.contains("tiny paw"))
        capture("library-postcard")
        app.buttons["village-Gazette"].tap()
        XCTAssertEqual(app.staticTexts["gazetteHeadline"].label, "Books out of tins, back on shelves")
        capture("gazette-library-headline")
        app.buttons["village-Stamps"].tap()
        XCTAssertEqual(app.staticTexts["stampCount"].label, "1 of 19 stamps")
        let stamp = app.staticTexts["stamp-village.library"]
        for _ in 0..<6 where !stamp.exists { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(stamp.waitForExistence(timeout: 4))
        XCTAssertEqual(stamp.value as? String, "Earned")
        capture("achievement-book")
        app.buttons["Close map"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label IN %@", ["2500", "2,500"])).firstMatch.waitForExistence(timeout: 4), "500 coins left the shared purse")

        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        openMap(app)
        XCTAssertEqual(app.buttons["landmark-library"].value as? String, "Restored")
        app.buttons["landmark-library"].tap()
        XCTAssertTrue(app.staticTexts["moment-library"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["restore-library"].exists, "A project is paid for once")
        capture("library-after-continue")
    }

    func testARareVisitorWaitsAndLeavesALetter() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-village-visitor", "-reduce-motion-fixture"]
        app.launchIntoCafe()
        let link = app.buttons["openVillage"]
        app.buttons["tabPlaces"].tap()
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        XCTAssertTrue(link.label.contains("Inky is waiting at Lantern Library"))
        link.tap()
        app.buttons["landmark-library"].tap()
        let meet = app.buttons["meet-library"]
        XCTAssertTrue(meet.waitForExistence(timeout: 4))
        capture("inky-waiting")
        meet.tap()
        XCTAssertTrue(app.staticTexts["Inky’s letter is in the post"].waitForExistence(timeout: 4))
        app.buttons["village-Post"].tap()
        app.buttons["mail-guest.library"].tap()
        XCTAssertTrue(app.staticTexts["letterBody"].label.contains("Inky, travelling writer"))
        capture("inky-letter")
    }
}
