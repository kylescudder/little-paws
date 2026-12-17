import XCTest

/// Creative tools as a player meets them: save slots, the sandbox, photo mode and the album,
/// the outside of the café, layouts, undo and favourites. Runs on the UI test save only.
@MainActor final class CreativeJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }
    private func skipTutorial(_ app: XCUIApplication) {
        let skip = app.buttons["Skip tutorial"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
    }
    private func rename(_ app: XCUIApplication, to name: String) {
        app.buttons["tabYour café"].tap()
        let field = app.textFields["cafeName"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 24) + name)
        app.buttons["Close panel"].tap()
    }
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<14 {
            if element.isHittable { return }
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        }
    }
    private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launchArguments = ["-ui-testing", "-season-summer", "-weather-clear"]
        app.launch()
        XCTAssertTrue(app.buttons["enterCafe"].waitForExistence(timeout: 10))
    }

    func testSaveSlotsKeepCafesApartAndTheSandboxLeavesContinueAlone() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-season-summer", "-weather-clear"]
        app.launchIntoCafe()
        skipTutorial(app)
        rename(app, to: "Apricot")
        app.buttons["Main menu"].tap()
        let enter = app.buttons["enterCafe"]
        XCTAssertEqual(enter.value as? String, "Day 1 · Apricot")
        app.buttons["Save slots"].tap()
        XCTAssertTrue(app.buttons["slot-second"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["slot-first"].label, "Continue Slot 1")
        XCTAssertEqual(app.buttons["slot-second"].label, "Start Slot 2")
        capture("save-slots-first-cafe")

        app.buttons["slot-second"].tap()
        skipTutorial(app)
        XCTAssertEqual(element(app, "coins").label, "900")
        rename(app, to: "Berry")
        app.buttons["Main menu"].tap()
        XCTAssertEqual(enter.value as? String, "Day 1 · Berry")

        app.buttons["Save slots"].tap()
        app.buttons["slot-sandbox"].tap()
        XCTAssertTrue(element(app, "coins").waitForExistence(timeout: 5))
        XCTAssertEqual(element(app, "coins").label, "∞ Sandbox")
        XCTAssertFalse(app.buttons["Skip tutorial"].exists, "No tutorial in the sandbox")
        capture("sandbox-cafe")
        app.buttons["Main menu"].tap()
        XCTAssertEqual(enter.value as? String, "Day 1 · Berry", "Continue still opens the last regular café")

        relaunch(app)
        XCTAssertEqual(enter.value as? String, "Day 1 · Berry")
        app.buttons["Save slots"].tap()
        XCTAssertTrue(app.staticTexts["Apricot"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["On Continue"].exists)
        capture("save-slots-three-cafes")
        app.buttons["startOver-second"].tap()
        let alert = app.alerts["Start Slot 2 over?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.element(boundBy: 1).label.contains("Berry (Day 1)"))
        capture("start-over-confirmation")
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["Berry"].exists, "Cancelling keeps the café")
        app.buttons["startOver-second"].tap()
        app.alerts["Start Slot 2 over?"].buttons["Start over"].tap()
        XCTAssertTrue(app.buttons["Skip tutorial"].waitForExistence(timeout: 5), "A fresh café starts with Ollie's guide")
        app.buttons["Main menu"].tap()
        app.buttons["Save slots"].tap()
        XCTAssertTrue(app.staticTexts["Apricot"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Berry"].exists)
    }

    func testPhotoModeHidesTheHudAndTheAlbumKeepsPictures() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-season-autumn", "-weather-clear"]
        app.launchIntoCafe()
        skipTutorial(app)
        app.buttons["photoMode"].tap()
        let shutter = app.buttons["takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        for hud in ["tabDecorate", "openCafe", "Main menu", "photoMode"] { XCTAssertFalse(app.buttons[hud].exists, hud) }
        XCTAssertFalse(element(app, "coins").exists)
        capture("photo-mode-controls")
        app.buttons["Hide controls"].tap()
        XCTAssertFalse(shutter.exists)
        XCTAssertEqual(app.buttons.count, 0, "Nothing but the café on screen")
        capture("photo-mode-hud-free")
        app.otherElements["cafeFloor"].tap()
        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        shutter.tap()
        XCTAssertTrue(element(app, "photoNote").waitForExistence(timeout: 5))
        app.buttons["Outside"].tap()
        XCTAssertTrue(element(app, "streetView").waitForExistence(timeout: 5))
        XCTAssertTrue((element(app, "streetView").value as? String ?? "").hasPrefix("Walnut façade"))
        capture("photo-mode-outside")
        shutter.tap()
        XCTAssertTrue(app.buttons["Album · 2"].waitForExistence(timeout: 5))
        app.buttons["openAlbum"].tap()
        XCTAssertEqual(element(app, "albumCount").label, "2 pictures")
        capture("photo-album")
        element(app, "albumPhoto").tap()
        XCTAssertTrue(element(app, "albumEnlarged").waitForExistence(timeout: 5))
        capture("photo-album-enlarged")
        app.buttons["All photos"].tap()
        app.buttons["Close album"].tap()
        app.buttons["leavePhotoMode"].tap()
        XCTAssertTrue(app.buttons["tabDecorate"].waitForExistence(timeout: 5))

        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        app.buttons["photoMode"].tap()
        XCTAssertTrue(app.buttons["Album · 2"].waitForExistence(timeout: 5), "Photos survive relaunch")
    }

    func testTheDayEndsWithAMemoryInTheAlbum() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-closing-time", "-season-winter", "-weather-snow"]
        app.launchIntoCafe()
        XCTAssertTrue(element(app, "dayMemoryNote").waitForExistence(timeout: 20))
        capture("day-memory-review")
        app.buttons["nextDay"].tap()
        app.buttons["photoMode"].tap()
        app.buttons["openAlbum"].tap()
        let memory = element(app, "albumPhoto")
        XCTAssertTrue(memory.waitForExistence(timeout: 5))
        XCTAssertTrue(memory.label.hasPrefix("Day 1 at Little Paws:"), memory.label)
        memory.tap()
        capture("day-memory-photo")
    }

    func testOutsideLayoutsUndoAndFavourites() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-season-spring", "-weather-clear"]
        app.launchIntoCafe()
        skipTutorial(app)
        app.buttons["tabDecorate"].tap()
        app.buttons["Outside"].tap()
        let street = element(app, "streetView")
        XCTAssertTrue(street.waitForExistence(timeout: 5))
        app.buttons["Sage façade"].tap()
        app.buttons["Scalloped awning"].tap()
        let roses = app.buttons["Left bed Roses"]
        scrollTo(roses, in: app)
        roses.tap()
        XCTAssertTrue((street.value as? String ?? "").contains("Sage façade, berry scalloped awning"))
        XCTAssertTrue((street.value as? String ?? "").contains("roses and ferns beds"))
        XCTAssertEqual(element(app, "coins").label, "900", "Outside finishes are free")
        capture("outside-customised")

        app.buttons["Layouts"].tap()
        let garden = app.buttons["Use Garden tearoom"]
        scrollTo(garden, in: app)
        garden.tap()
        let confirm = app.alerts["Use Garden tearoom?"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertTrue(confirm.staticTexts.element(boundBy: 1).label.contains("140 coins"))
        capture("layout-price-confirmation")
        confirm.buttons["Buy and arrange"].tap()
        XCTAssertEqual(element(app, "coins").label, "760")
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("9 decorations"))
        app.buttons["Undo decorating"].firstMatch.tap()
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("8 decorations"))
        XCTAssertEqual(element(app, "coins").label, "760", "Undo keeps purchases")
        app.buttons["Redo decorating"].firstMatch.tap()
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("9 decorations"))

        let field = app.textFields["layoutName"]
        scrollTo(field, in: app)
        field.tap()
        field.typeText("Sunny\n")
        app.buttons["saveLayout"].tap()
        XCTAssertTrue(app.buttons["Use Sunny"].waitForExistence(timeout: 5))
        field.tap()
        field.typeText("sunny\n")
        app.buttons["saveLayout"].tap()
        XCTAssertTrue(app.alerts["Replace “sunny”?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Cancel"].tap()
        app.buttons["Close panel"].tap()
        let floor = app.otherElements["cafeFloor"]
        floor.swipeUp()
        capture("garden-preset-with-patio")

        app.buttons["tabDecorate"].tap()
        app.buttons["Furniture"].tap()
        app.buttons.matching(NSPredicate(format: "label == 'Lamps' OR label CONTAINS 'Category'")).firstMatch.tap()
        app.buttons["Chairs"].firstMatch.tap()
        app.buttons["Customise Armchair"].tap()
        app.buttons["Add to favourites"].tap()
        XCTAssertTrue(app.buttons["Remove from favourites"].exists)
        app.buttons["All chairs"].tap()
        app.buttons.matching(NSPredicate(format: "label == 'Chairs' OR label CONTAINS 'Category'")).firstMatch.tap()
        app.buttons["Favourites"].firstMatch.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Favourite Armchair'")).firstMatch.waitForExistence(timeout: 5))
        capture("favourite-looks")

        relaunch(app)
        app.buttons["enterCafe"].tap()
        app.buttons["tabDecorate"].tap()
        app.buttons["Layouts"].tap()
        XCTAssertTrue(app.buttons["Use Sunny"].waitForExistence(timeout: 5), "Layouts survive relaunch")
        app.buttons["Outside"].tap()
        XCTAssertTrue((element(app, "streetView").value as? String ?? "").contains("3 pieces"))
        XCTAssertTrue(element(app, "patioSummary").label.contains("2 seats outside"))
        capture("outside-after-relaunch")
    }
}
