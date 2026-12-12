import XCTest

@MainActor final class WeatherJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        shot.name=name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func scene(season: String, weather: String, evening: Bool = false) -> XCUIApplication {
        let app=XCUIApplication()
        app.launchArguments=["-ui-testing","-reset-ui-test-save","-season-\(season)","-weather-\(weather)"]
        if evening { app.launchArguments.append("-weather-evening") }
        app.launchIntoCafe()
        let floor=app.otherElements["cafeFloor"]
        XCTAssertTrue(floor.waitForExistence(timeout:10))
        XCTAssertTrue(floor.label.contains("\(season.capitalized), \(weather == "windy" ? "Breezy" : weather.capitalized) outside"))
        XCTAssertTrue(floor.label.contains("8 decorations"), "Weather must not furnish the player's café")
        return app
    }
    func testWinterSnowAndWarmChosenLamps() {
        let app=scene(season:"winter",weather:"snow",evening:true)
        XCTAssertTrue(app.buttons["Resume service"].exists)
        capture("winter-snow-warm-interior")
        app.buttons["tabDecorate"].tap()
        app.buttons["Customise Floor lamp"].tap()
        XCTAssertTrue(app.buttons["Buy Floor lamp"].waitForExistence(timeout:5))
        XCTAssertFalse(app.buttons["Buy Floor lamp"].isEnabled, "Paused service still protects decoration purchases")
        capture("detailed-lamps-in-player-catalogue")
    }
    func testAutumnRainAndLeaves() {
        _=scene(season:"autumn",weather:"rain")
        capture("autumn-rain-and-leaves")
        _=scene(season:"autumn",weather:"rain",evening:true)
        capture("rainy-afternoon-amber-lamps")
    }
    func testSummerClearSkyAndMaterialDetails() {
        let app=scene(season:"summer",weather:"clear")
        capture("summer-sun-and-textured-furniture")
        app.buttons["tabDecorate"].tap()
        capture("textured-furniture-catalogue")
    }
    func testSpringBreezeAndBlossoms() {
        _=scene(season:"spring",weather:"windy")
        capture("spring-breeze-and-blossoms")
    }
    func testRainSpellSpansDaysAndRelaunch() {
        let app=XCUIApplication()
        app.launchArguments=["-ui-testing","-reset-ui-test-save","-season-autumn","-weather-rain","-weather-review"]
        app.launchIntoCafe()
        XCTAssertTrue(app.buttons["nextDay"].waitForExistence(timeout:10))
        app.buttons["nextDay"].tap()
        let status=app.descendants(matching:.any).matching(identifier:"weatherStatus").firstMatch
        XCTAssertTrue(status.waitForExistence(timeout:5))
        XCTAssertTrue(status.label.contains("Rain"))
        XCTAssertEqual(status.value as? String,"1 café day in this weather spell")
        app.buttons["tabYour café"].tap() // Persist the current neighbourhood through the real UI.
        app.buttons["tabYour café"].tap()
        app.terminate()
        app.launchArguments=["-ui-testing","-season-autumn"]
        app.launchIntoCafe()
        XCTAssertTrue(status.waitForExistence(timeout:10))
        XCTAssertTrue(status.label.contains("Rain"))
        XCTAssertEqual(status.value as? String,"1 café day in this weather spell")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format:"label BEGINSWITH 'Day 2'")).firstMatch.exists)
        capture("same-rain-spell-on-second-morning-after-relaunch")
    }
    func testRainAnimatesWhilePreparationClockStaysStill() {
        let app=scene(season:"autumn",weather:"rain")
        let before=XCUIScreen.main.screenshot().image.pngData()
        capture("rain-animation-first-frame")
        Thread.sleep(forTimeInterval:1.3)
        let after=XCUIScreen.main.screenshot().image.pngData()
        XCTAssertNotEqual(before,after,"Outdoor rain should move during untimed preparation")
        XCTAssertTrue(app.staticTexts["900"].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format:"label BEGINSWITH 'Day 1'")).firstMatch.exists)
        capture("rain-animation-later-frame")
    }
    func testReduceMotionKeepsWeatherSceneStatic() {
        let app=XCUIApplication()
        app.launchArguments=["-ui-testing","-reset-ui-test-save","-season-autumn","-weather-rain","-reduce-motion-fixture"]
        app.launchIntoCafe()
        XCTAssertTrue(app.otherElements["cafeFloor"].waitForExistence(timeout:10))
        let before=XCUIScreen.main.screenshot().image.pngData()
        Thread.sleep(forTimeInterval:1.3)
        let after=XCUIScreen.main.screenshot().image.pngData()
        XCTAssertEqual(before,after,"Reduce Motion should keep the complete weather scene still")
        capture("reduce-motion-static-rain-scene")
    }
}
