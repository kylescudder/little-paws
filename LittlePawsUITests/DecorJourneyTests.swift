import XCTest

@MainActor final class DecorJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        shot.name=name
        shot.lifetime = .keepAlways
        add(shot)
    }
    /// Taps the centre of a café tile, using the same scene geometry as the renderer.
    private func tapTile(_ app: XCUIApplication, column: Int, row: Int) {
        let floor=app.otherElements["cafeFloor"]
        let frame=floor.frame
        let scale=max(frame.width/500,frame.height/310)
        let x=30+Double(column)*44+22, y=100+Double(row)*31+15
        floor.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:(frame.width-500*scale)/2+x*scale,dy:(frame.height-310*scale)/2+y*scale)).tap()
    }
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.isHittable { return }
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        }
    }
    func testChooseStylesRestylePiecesAndRepaintTheRoom() {
        let app=XCUIApplication()
        app.launchArguments=["-ui-testing","-reset-ui-test-save","-season-autumn","-weather-clear"]
        app.launch()
        XCTAssertTrue(app.otherElements["cafeFloor"].waitForExistence(timeout:10))

        // Choose a wingback armchair in emerald before buying it.
        app.buttons["tabDecorate"].tap()
        app.buttons.matching(NSPredicate(format:"label == 'Lamps' OR label CONTAINS 'Category'")).firstMatch.tap()
        app.buttons["Chairs"].firstMatch.tap()
        app.buttons["Customise Armchair"].tap()
        app.buttons["Wingback upholstery"].tap()
        let emerald=app.buttons["Emerald fabric"]
        scrollTo(emerald, in: app)
        emerald.tap()
        XCTAssertEqual(app.staticTexts["chosenLook"].label,"Wingback · Emerald")
        XCTAssertEqual(app.buttons["Emerald fabric"].value as? String,"Selected")
        capture("armchair-styles-and-fabrics")
        let buy=app.buttons["Buy Armchair"]
        scrollTo(buy, in: app)
        buy.tap()
        XCTAssertTrue(app.staticTexts["Placing Armchair"].waitForExistence(timeout:5))
        XCTAssertEqual(app.staticTexts["dockLook"].label,"Wingback · Emerald")
        capture("placing-with-look-picker")
        tapTile(app, column: 7, row: 3)
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("9 decorations"))

        // Restyle the table that was already in the café: free, and keeps its spot.
        let coins=app.descendants(matching:.any)["coins"].firstMatch.label
        app.buttons["tabDecorate"].tap()
        app.buttons["restylePiece"].tap()
        XCTAssertTrue(app.staticTexts["Tap a piece to restyle it"].waitForExistence(timeout:5))
        tapTile(app, column: 2, row: 2)
        XCTAssertTrue(app.staticTexts["Restyling Wooden table"].waitForExistence(timeout:5))
        app.buttons["Picnic bench shape"].tap()
        app.buttons["Cherry wood"].tap()
        XCTAssertEqual(app.staticTexts["dockLook"].label,"Picnic bench · Cherry")
        XCTAssertEqual(app.descendants(matching:.any)["coins"].firstMatch.label,coins,"Restyling is free")
        capture("restyled-table-in-place")
        app.buttons["finishDecorating"].tap()

        // Walls and floor: pattern then colourway.
        app.buttons["tabDecorate"].tap()
        app.buttons["Walls"].tap()
        let gingham=app.buttons["Use Strawberry gingham walls"]
        scrollTo(gingham, in: app)
        gingham.tap()
        XCTAssertEqual(gingham.value as? String,"Selected")
        capture("gingham-walls-swatches")
        app.buttons["Floor"].tap()
        let checker=app.buttons["Use Black & white checkerboard floor"]
        scrollTo(checker, in: app)
        checker.tap()
        XCTAssertEqual(checker.value as? String,"Selected")
        app.buttons["tabDecorate"].tap()
        capture("repainted-cafe")

        // Everything survives a relaunch.
        app.terminate()
        app.launchArguments=["-ui-testing","-season-autumn","-weather-clear"]
        app.launch()
        XCTAssertTrue(app.otherElements["cafeFloor"].waitForExistence(timeout:10))
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("9 decorations"))
        app.buttons["tabDecorate"].tap()
        app.buttons["restylePiece"].tap()
        tapTile(app, column: 2, row: 2)
        XCTAssertTrue(app.staticTexts["Restyling Wooden table"].waitForExistence(timeout:5))
        XCTAssertEqual(app.staticTexts["dockLook"].label,"Picnic bench · Cherry")
        tapTile(app, column: 7, row: 3)
        XCTAssertTrue(app.staticTexts["Restyling Armchair"].waitForExistence(timeout:5))
        XCTAssertEqual(app.staticTexts["dockLook"].label,"Wingback · Emerald")
        app.buttons["finishDecorating"].tap()
        app.buttons["tabDecorate"].tap()
        app.buttons["Walls"].tap()
        let restored=app.buttons["Use Strawberry gingham walls"]
        scrollTo(restored, in: app)
        XCTAssertEqual(restored.value as? String,"Selected")
        capture("decor-restored-after-relaunch")
    }
}
