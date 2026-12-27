import XCTest

@MainActor final class RecipeBookJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func launch(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-season-autumn", "-weather-clear"] + (reset ? ["-reset-ui-test-save", "-recipe-book-fixture"] : [])
        app.launchIntoCafe()
        XCTAssertTrue(app.buttons["tabMenu"].waitForExistence(timeout: 10))
        return app
    }
    private func anything(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func testSpecialsChaptersBookAndSignatureAcrossARelaunch() {
        continueAfterFailure = false
        var app = launch(reset: true)
        app.buttons["tabMenu"].tap()
        XCTAssertTrue(app.otherElements["todaysSpecial"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Garden quiche"].exists)
        XCTAssertTrue(anything(app, containing: "of 30 recipes discovered").exists)
        capture("menu-with-todays-special")

        app.buttons["Add Garden quiche to the menu"].tap()
        XCTAssertTrue(anything(app, containing: "Guests ask for it more often today").waitForExistence(timeout: 5))
        app.buttons["Lunch"].tap()
        XCTAssertTrue(app.staticTexts["Cheese toastie"].waitForExistence(timeout: 5))
        XCTAssertTrue(anything(app, containing: "Prices above 21 coins may reduce sales.").exists)
        XCTAssertFalse(app.staticTexts["Cloud latte"].exists, "The chapter filter keeps a long menu short")
        capture("menu-lunch-chapter")

        app.buttons["Recipe book"].tap()
        XCTAssertTrue(anything(app, containing: "of 30 pages").waitForExistence(timeout: 5))
        capture("recipe-book-pages")
        // Drag the panel from its summary line so the plates come into view, then back.
        let summary = anything(app, containing: "of 30 pages").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let higher = summary.withOffset(CGVector(dx: 0, dy: -240))
        summary.press(forDuration: 0.05, thenDragTo: higher)
        XCTAssertFalse(app.otherElements["recipePage"].exists, "Scrolling never opens a page")
        capture("recipe-book-illustrations")
        higher.press(forDuration: 0.05, thenDragTo: summary.withOffset(CGVector(dx: 0, dy: 200)))
        app.buttons["Teas"].tap()
        app.buttons["recipe-tea"].tap()
        XCTAssertTrue(app.otherElements["recipePage"].waitForExistence(timeout: 5))
        XCTAssertTrue(anything(app, containing: "Garden party").exists, "Pairings are listed on the page")
        app.buttons["makeSignature"].tap()
        XCTAssertTrue(app.buttons["Signature dish. Tap to clear"].waitForExistence(timeout: 5))
        capture("recipe-page-signature")

        app.buttons["Seasonal"].tap()
        app.buttons["recipe-gingerbread"].tap()
        XCTAssertTrue(anything(app, containing: "From day 26").waitForExistence(timeout: 5))
        capture("locked-seasonal-page")
        app.buttons["Close panel"].tap()

        app.buttons["openCafe"].tap()
        XCTAssertTrue(app.buttons["Pause service"].waitForExistence(timeout: 5), "The café opens with the new menu")
        sleep(12)
        capture("new-dishes-on-service-trays")

        app.terminate()
        app = launch(reset: false)
        app.buttons["tabMenu"].tap()
        XCTAssertTrue(anything(app, containing: "Signature dish: Garden tea").waitForExistence(timeout: 5), "Signature survives a relaunch")
        capture("signature-after-relaunch")
    }
}
