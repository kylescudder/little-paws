import XCTest

@MainActor final class ReadingNookJourneyTests: XCTestCase {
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
    func testComfyChairBesideTheLampBecomesAReadingNook() {
        let app=launch(["-season-autumn","-weather-rain"])
        let floor=app.otherElements["cafeFloor"]
        XCTAssertTrue(floor.label.contains("0 reading nooks"))
        capture("dim-morning-with-one-lamp")
        app.buttons["tabDecorate"].tap()
        XCTAssertTrue(app.staticTexts["Lights the tiles around it"].firstMatch.exists)
        app.buttons.matching(NSPredicate(format:"label == 'Lamps' OR label CONTAINS 'Category'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Chairs"].firstMatch.waitForExistence(timeout:5))
        app.buttons["Chairs"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Comfy · reading nook by a lamp"].firstMatch.waitForExistence(timeout:5))
        capture("comfy-chairs-in-catalogue")
        app.buttons["Customise Armchair"].tap()
        app.buttons["Buy Armchair"].tap()
        XCTAssertTrue(app.staticTexts["Placing Armchair"].waitForExistence(timeout:5))
        let frame=floor.frame
        let scale=max(frame.width/500,frame.height/310)
        // Column 7, row 3 sits diagonally beside the starting lamp at column 8, row 2.
        floor.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:(frame.width-500*scale)/2+360*scale,dy:(frame.height-310*scale)/2+208*scale)).tap()
        XCTAssertTrue(floor.label.contains("1 reading nook,"))
        XCTAssertFalse(app.staticTexts["Placing Armchair"].exists)
        capture("open-book-waits-in-the-lamplit-chair")
    }
    func testReadersSettleInLamplitChairsDuringRainyService() {
        let app=launch(["-season-autumn","-weather-rain","-reading-nook-fixture","-reading-afternoon"])
        XCTAssertTrue(app.otherElements["cafeFloor"].label.contains("2 reading nooks"), "The chair far from any lamp stays an ordinary chair")
        XCTAssertTrue(app.buttons["Resume service"].exists)
        capture("readers-by-lamplight-paused")
        app.buttons["Resume service"].tap()
        let first=XCUIScreen.main.screenshot().image.pngData()
        capture("readers-animation-first-frame")
        Thread.sleep(forTimeInterval:1.6)
        XCTAssertNotEqual(first,XCUIScreen.main.screenshot().image.pngData())
        capture("readers-animation-later-frame")
        // A short frame sequence for reviewing page turns, blinks and rising steam.
        for frame in 0..<12 {
            capture(String(format:"readers-sequence-%02d",frame))
            Thread.sleep(forTimeInterval:0.25)
        }
    }
    func testClearMorningWindowsLightTheRoomWithoutLamps() {
        _=launch(["-season-summer","-weather-clear","-reading-nook-fixture"])
        capture("clear-morning-window-light")
        _=launch(["-season-winter","-weather-snow","-reading-nook-fixture","-reading-afternoon","-reduce-motion-fixture"])
        capture("snowy-evening-reading-nooks")
    }
}
