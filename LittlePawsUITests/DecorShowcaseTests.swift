import XCTest

/// Screenshot evidence for the customisation catalogue: furnished rooms in daylight and lamplight,
/// every catalogue category, every piece's styles and colours, and every floor and wall pattern.
@MainActor final class DecorShowcaseTests: XCTestCase {
    private let rooms = ["library", "garden", "bakery", "modern", "cabin"]
    private let catalogue: [(String, [String])] = [
        ("Shelves", ["Bookshelf", "Cubby shelf"]),
        ("Tables", ["Wooden table", "Stone-top table", "Tablecloth table"]),
        ("Chairs", ["Wooden chair", "Stool", "Armchair", "Wicker chair", "Mushroom chair"]),
        ("Lamps", ["Floor lamp", "Side-table lamp"]),
        ("Plants", ["Small potted plant", "Large potted plant"]),
        ("Wall art", ["Framed print", "Gallery trio", "Bunting", "Wall clock"]),
        ("Counters", ["Bakery counter", "Pastry case"]),
        ("Rugs", ["Rug", "Round rug"]),
        ("Menu boards", ["Menu board", "Noticeboard"])
    ]
    private func capture(_ name: String) {
        let shot=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        shot.name=name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app=XCUIApplication()
        app.launchArguments=["-ui-testing","-reset-ui-test-save"]+arguments
        app.launchIntoCafe()
        XCTAssertTrue(app.otherElements["cafeFloor"].waitForExistence(timeout:10))
        return app
    }
    func testFurnishedRoomsInDaylightAndLamplight() {
        for room in rooms {
            let day=launch(["-decor-room-\(room)","-season-summer","-weather-clear"])
            XCTAssertTrue(day.otherElements["cafeFloor"].label.contains("13 decorations"), room)
            capture("room-\(room)-day")
            day.terminate()
            _=launch(["-decor-room-\(room)","-season-autumn","-weather-rain","-weather-evening"])
            capture("room-\(room)-evening")
        }
    }
    func testEveryCataloguePageAndPiece() {
        // Keep the room behind the catalogue still while inspecting its swatches.
        let app = launch(["-reduce-motion-fixture"])
        continueAfterFailure = false
        app.buttons["tabDecorate"].tap()
        var current="Lamps"
        for (category, pieces) in catalogue {
            if category != current {
                app.buttons.matching(NSPredicate(format:"label == %@ OR label CONTAINS 'Category'", current)).firstMatch.tap()
                let option = app.buttons[category].firstMatch
                XCTAssertTrue(option.exists || option.waitForExistence(timeout: 5))
                option.tap()
                current=category
            }
            capture("catalogue-\(category)")
            for piece in pieces {
                let customise = app.buttons["Customise \(piece)"].firstMatch
                XCTAssertTrue(customise.exists || customise.waitForExistence(timeout: 5), piece)
                customise.tap()
                let buy = app.buttons["Buy \(piece)"].firstMatch
                XCTAssertTrue(buy.exists || buy.waitForExistence(timeout: 5), piece)
                capture("piece-\(piece)-styles")
                app.scrollViews.firstMatch.swipeUp(velocity: .slow)
                capture("piece-\(piece)-colours")
                // XCTest scrolls to the back button as part of the tap.
                app.buttons["All \(category.lowercased())"].firstMatch.tap()
            }
        }
    }
    func testEveryFloorAndWallPattern() {
        let app=launch([])
        for section in ["Floor", "Walls"] {
            app.buttons["tabDecorate"].tap()
            app.buttons[section].tap()
            for page in 0..<9 {
                capture("\(section.lowercased())-swatches-\(page)")
                app.scrollViews.firstMatch.swipeUp(velocity: .slow)
            }
            app.buttons["tabDecorate"].tap()
        }
    }
}
