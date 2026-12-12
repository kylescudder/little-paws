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
        app.launchIntoCafe()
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
        app.launchIntoCafe()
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
    private func roomSize(_ app: XCUIApplication, _ squares: String) -> XCUIElement {
        app.descendants(matching:.any).matching(NSPredicate(format:"identifier == 'roomSize' AND label BEGINSWITH %@",squares)).firstMatch
    }
    private func buy(_ app: XCUIApplication, square: String, price: String, preview: String) {
        let plot=app.buttons[square]
        XCTAssertTrue(plot.waitForExistence(timeout:5), square)
        plot.tap()
        XCTAssertEqual(plot.value as? String, "Selected")
        XCTAssertTrue(app.staticTexts[preview].waitForExistence(timeout:5), preview)
        XCTAssertTrue(app.staticTexts[price].exists, price)
        app.buttons["expandRoom"].tap()
    }
    func testBuySquaresAnywhereAroundTheCafeFromThePlan() {
        let app=XCUIApplication()
        app.launchArguments=["-ui-testing","-reset-ui-test-save","-expansion-fixture","-season-autumn","-weather-clear"]
        app.launchIntoCafe()
        XCTAssertTrue(app.otherElements["cafeFloor"].waitForExistence(timeout:10))
        app.buttons["tabDecorate"].tap()
        app.buttons["Room"].tap()
        XCTAssertTrue(roomSize(app, "0 new squares").waitForExistence(timeout:5))
        XCTAssertTrue(app.descendants(matching:.any)["roomPlan"].exists)
        XCTAssertTrue(app.staticTexts["Next square: 500 coins"].exists)
        // Only squares touching the café are offered, and never the kitchen's wall or the door's path.
        XCTAssertFalse(app.buttons["plot6_0"].exists)
        XCTAssertFalse(app.buttons["plot0_-1"].exists)
        XCTAssertFalse(app.buttons["plot3_3"].exists)

        buy(app, square: "plot5_0", price: "500 coins", preview: "A new square on the right")
        XCTAssertTrue(roomSize(app, "1 new square").waitForExistence(timeout:5))
        capture("room-plan-one-square")
        XCTAssertTrue(app.buttons["plot6_0"].waitForExistence(timeout:5), "The next square along is now in reach")
        // Each square costs one more share than the last, wherever it goes.
        buy(app, square: "plot-1_2", price: "1,000 coins", preview: "A new square on the left")
        XCTAssertTrue(roomSize(app, "2 new squares").waitForExistence(timeout:5))
        buy(app, square: "plot2_-1", price: "1,500 coins", preview: "A new square at the back")
        XCTAssertTrue(roomSize(app, "3 new squares").waitForExistence(timeout:5))
        capture("room-plan-three-squares")
        app.buttons["plot1_3"].tap()
        XCTAssertTrue(app.staticTexts["2,000 coins"].waitForExistence(timeout:5))
        app.buttons["expandRoom"].tap()
        XCTAssertTrue(app.descendants(matching:.any).matching(NSPredicate(format:"label == %@","Save 2,000 coins to expand the café.")).firstMatch.waitForExistence(timeout:5))
        app.buttons["OK"].tap()
        app.buttons["tabDecorate"].tap()
        capture("cafe-with-three-new-squares")
        app.otherElements["cafeFloor"].pinch(withScale:0.5, velocity:-1)
        capture("cafe-with-three-new-squares-pinched-out")

        app.terminate()
        app.launchArguments=["-ui-testing","-season-autumn","-weather-clear"]
        app.launchIntoCafe()
        XCTAssertTrue(app.otherElements["cafeFloor"].waitForExistence(timeout:10))
        app.buttons["tabDecorate"].tap()
        app.buttons["Room"].tap()
        XCTAssertTrue(roomSize(app, "3 new squares").waitForExistence(timeout:5))
    }
}
