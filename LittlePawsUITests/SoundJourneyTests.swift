import XCTest

/// The sound mix in the real app: three independent levels that survive a relaunch,
/// and layers that follow the weather, the guests and pause.
@MainActor final class SoundJourneyTests: XCTestCase {
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func openSound(_ app: XCUIApplication) -> XCUIElement {
        let tab = app.buttons["tabYour café"]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
        let music = app.sliders["musicVolume"]
        XCTAssertTrue(music.waitForExistence(timeout: 5))
        // Small drags until the sliders sit inside the panel and above the tool dock.
        let panel = app.scrollViews.containing(.slider, identifier: "musicVolume").firstMatch
        let effects = app.sliders["effectsVolume"]
        func clear() -> CGRect {
            var area = panel.frame
            area.size.height = min(area.maxY, app.buttons["tabMenu"].frame.minY) - area.minY - 8
            return area
        }
        // Each drag covers only the distance still missing: a fixed step can jump past the spot where both fit.
        for _ in 0..<12 where !clear().contains(effects.frame) || !clear().contains(music.frame) {
            let area = clear()
            let below = effects.frame.maxY - area.maxY
            let distance = below > 0 ? -(below + 12) : area.minY - music.frame.minY + 12
            let reach = min(max(distance, -area.height * 0.6), area.height * 0.6)
            let start = panel.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: reach < 0 ? 0.8 : 0.15))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: reach)),
                        withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertTrue(clear().contains(music.frame) && clear().contains(effects.frame), "Every sound level fits in the panel at once")
        return music
    }

    private func waitFor(_ element: XCUIElement, toContain text: String, _ expected: Bool = true, timeout: TimeInterval = 20) -> Bool {
        let predicate = NSPredicate(format: expected ? "label CONTAINS %@" : "NOT (label CONTAINS %@)", text)
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout) == .completed
    }

    func testMixLevelsPersistAndLayersFollowRainGuestsAndPause() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-test-sound", "-reset-ui-test-save", "-weather-rain", "-season-autumn"]
        app.launchIntoCafe()
        let skip = app.buttons["Skip tutorial"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }

        let music = openSound(app)
        let ambience = app.sliders["ambienceVolume"], effects = app.sliders["effectsVolume"]
        XCTAssertEqual(music.value as? String, "65%")
        XCTAssertEqual(ambience.value as? String, "70%")
        XCTAssertEqual(effects.value as? String, "70%")
        let heard = app.staticTexts["soundNowPlaying"]
        XCTAssertTrue(waitFor(heard, toContain: "Rain on the windows"), heard.label)
        XCTAssertTrue(waitFor(heard, toContain: "Window Seat"), heard.label)
        XCTAssertFalse(heard.label.contains("chatter"), "no guests before opening")
        capture("01-sound-defaults-rainy-morning")

        // Each control is independent: silence the music, soften the effects, leave the room alone.
        // adjust only aims for a position; on a slow simulator the drag can end early, so let it finish the job.
        for _ in 0..<3 where music.value as? String != "0%" { music.adjust(toNormalizedSliderPosition: 0) }
        effects.adjust(toNormalizedSliderPosition: 0.3)
        let softened = effects.value as? String
        XCTAssertNotEqual(softened, "70%")
        XCTAssertEqual(music.value as? String, "0%")
        XCTAssertEqual(ambience.value as? String, "70%")
        XCTAssertTrue(waitFor(heard, toContain: "Window Seat", false, timeout: 5), heard.label)
        XCTAssertTrue(heard.label.contains("Rain on the windows"), heard.label)
        capture("02-music-off-effects-soft")
        app.buttons["Close panel"].tap()

        // Guests bring quiet chatter; pausing service stills the voices but keeps the rain.
        app.buttons["openCafe"].tap()
        let speed = app.buttons["Service speed 1 times"]
        if speed.waitForExistence(timeout: 3) { speed.tap(); app.buttons["Service speed 2 times"].tap() }
        _ = openSound(app)
        XCTAssertTrue(waitFor(heard, toContain: "Quiet chatter", timeout: 30), heard.label)
        // Debug builds report how many one-shots (door bell, steam, cups) actually started playing.
        let played = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != '0 effects'"), object: heard)
        XCTAssertEqual(XCTWaiter().wait(for: [played], timeout: 20), .completed, "\(heard.value ?? "")")
        capture("03-service-chatter-in-the-rain")
        app.buttons["Close panel"].tap()
        app.buttons["Pause service"].tap()
        _ = openSound(app)
        XCTAssertTrue(waitFor(heard, toContain: "Quiet chatter", false, timeout: 5), heard.label)
        XCTAssertTrue(heard.label.contains("Rain on the windows"), heard.label)
        capture("04-paused-service-voices-still")
        app.terminate()

        // The mix is the player's, not the save's: it returns after relaunch.
        app.launchArguments = ["-ui-testing", "-ui-test-sound", "-weather-rain", "-season-autumn"]
        app.launchIntoCafe()
        _ = openSound(app)
        XCTAssertEqual(app.sliders["musicVolume"].value as? String, "0%")
        XCTAssertEqual(app.sliders["ambienceVolume"].value as? String, "70%")
        XCTAssertEqual(app.sliders["effectsVolume"].value as? String, softened)
        XCTAssertTrue(app.buttons["Resume service"].exists, "service resumes paused after relaunch")
        capture("05-mix-restored-after-relaunch")
    }
}
