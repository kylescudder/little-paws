import XCTest

@MainActor final class CafeJourneyTests: XCTestCase {
    private func launchFresh(arguments: [String] = []) -> XCUIApplication {
        let app=XCUIApplication()
        app.launchArguments=["-ui-testing","-reset-ui-test-save"] + arguments
        app.launchIntoCafe()
        return app
    }
    private func screenshot(_ name:String) {
        let attachment=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        attachment.name=name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    func testCafeMenuControlsAreEasyToTap() {
        let app = launchFresh()
        app.buttons["tabMenu"].tap()
        let close = app.buttons["Close panel"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        screenshot("first-morning-menu-controls")

        let controls = ["Main menu", "photoMode", "openCafe", "Skip tutorial", "Close panel",
                        "Today's menu", "Recipe book", "All", "On the menu", "Coffee & cocoa",
                        "tabMenu", "tabCats", "tabPantry", "tabDecorate", "tabJournal",
                        "tabCalendar", "tabPlaces", "tabManager", "tabYour café"]
        for name in controls {
            let button = app.buttons[name]
            XCTAssertTrue(button.isHittable, name)
            let frame = button.frame
            XCTAssertGreaterThanOrEqual(frame.width, 44, name)
            XCTAssertGreaterThanOrEqual(frame.height, 44, name)
        }
        XCTAssertLessThan(app.scrollViews.firstMatch.frame.maxY, app.buttons["tabManager"].frame.minY)

        // Tap the padding, away from the text or symbol.
        let edge = CGVector(dx: 0.15, dy: 0.15)
        app.buttons["On the menu"].coordinate(withNormalizedOffset: edge).tap()
        XCTAssertTrue(app.buttons["On the menu"].isSelected)
        app.buttons["Recipe book"].coordinate(withNormalizedOffset: edge).tap()
        XCTAssertTrue(app.buttons["Recipe book"].isSelected)
        close.coordinate(withNormalizedOffset: edge).tap()
        XCTAssertFalse(close.exists)
    }

    func testPreparationCustomizationAndPersistence() {
        let app=launchFresh()
        XCTAssertTrue(app.buttons["openCafe"].waitForExistence(timeout:10))
        app.buttons["tabYour café"].tap()
        let field=app.textFields["cafeName"]
        field.tap()
        let old=field.value as? String ?? ""
        field.typeText(String(repeating:XCUIKeyboardKey.delete.rawValue,count:old.count)+"Paw & Pour\n")
        app.buttons["tabYour café"].tap()
        XCTAssertTrue(app.staticTexts["Paw & Pour"].exists)
        screenshot("renamed-cafe-landscape")
        app.buttons["tabDecorate"].tap()
        app.buttons["Customise Floor lamp"].tap()
        app.buttons["Buy Floor lamp"].tap()
        XCTAssertTrue(app.staticTexts["Placing Floor lamp"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Close panel"].exists, "Buying tucks the catalogue away")
        XCTAssertTrue(app.staticTexts["875"].exists)
        screenshot("furniture-purchased")
        let scene=app.otherElements.matching(NSPredicate(format:"label CONTAINS 'café floor,'")).firstMatch
        XCTAssertTrue(scene.exists)
        let frame=scene.frame
        let scale=max(frame.width/500,frame.height/310)
        let dx=(frame.width-500*scale)/2+360*scale
        let dy=(frame.height-310*scale)/2+208*scale
        scene.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:dx,dy:dy)).tap()
        XCTAssertTrue(scene.label.contains("9 decorations"))
        screenshot("lamp-placed-in-cafe")
        app.buttons["tabDecorate"].tap()
        app.buttons["Floor"].tap()
        let floorButton=app.buttons["Use Sage & cream checkerboard floor"]
        for _ in 0..<8 {
            if floorButton.isHittable { break }
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        }
        floorButton.tap()
        XCTAssertEqual(floorButton.value as? String,"Selected")
        screenshot("sage-floor-applied")
        app.buttons["tabDecorate"].tap()
        app.terminate()
        app.launchArguments=["-ui-testing"]
        app.launch()
        XCTAssertEqual(app.buttons["enterCafe"].value as? String, "Day 1 · Paw & Pour")
        app.buttons["enterCafe"].tap()
        XCTAssertTrue(app.staticTexts["Paw & Pour"].waitForExistence(timeout:10))
        app.buttons["tabDecorate"].tap()
        XCTAssertTrue(app.otherElements.matching(NSPredicate(format:"label CONTAINS '9 decorations'")).firstMatch.exists)
        screenshot("furniture-and-name-restored")
        app.buttons["Floor"].tap()
        for _ in 0..<8 {
            if floorButton.isHittable { break }
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertEqual(floorButton.value as? String,"Selected")
        screenshot("floor-restored-after-relaunch")
    }
    func testServicePauseResumeAndFullDayReview() {
        let app=launchFresh()
        app.buttons["openCafe"].tap()
        let pause=app.buttons["Pause service"]
        XCTAssertTrue(pause.waitForExistence(timeout:10))
        let hint = app.staticTexts["tutorialAction"]
        XCTAssertEqual(hint.label, "Tap pause")
        screenshot("first-service")
        pause.tap()
        XCTAssertTrue(app.buttons["Resume service"].exists)
        XCTAssertEqual(hint.label, "Tap play to resume")
        screenshot("paused-service")
        app.buttons["Resume service"].tap()
        XCTAssertEqual(hint.label, "Tap 1× to speed up")
        app.buttons["Service speed 1 times"].tap()
        XCTAssertFalse(hint.exists)
        app.buttons["Service speed 2 times"].tap()
        XCTAssertTrue(app.buttons["nextDay"].waitForExistence(timeout:100))
        XCTAssertTrue(app.staticTexts["A lovely little day"].exists)
        XCTAssertTrue(app.staticTexts["firstDayReview"].exists)
        XCTAssertTrue(app.scrollViews.firstMatch.frame.contains(app.buttons["nextDay"].frame),
                      "The first report should show the whole next-day button without scrolling")
        screenshot("day-report")
        app.buttons["nextDay"].tap()
        XCTAssertTrue(app.buttons["openCafe"].waitForExistence(timeout:5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format:"label BEGINSWITH 'Day 2'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Skip tutorial"].exists)
        screenshot("second-morning")
    }
    func testStockOrderAndStaffHiring() {
        let app=launchFresh(arguments:["-staff-unlock-fixture"])
        app.buttons["tabPantry"].tap()
        app.buttons["+5 · 15"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["19 left"].exists)
        screenshot("pantry-after-delivery")
        app.buttons["tabCats"].tap()
        let welcome=app.buttons["welcome-eddie"]
        for _ in 0..<8 {
            if welcome.isHittable { break }
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(welcome.waitForExistence(timeout:5))
        welcome.tap()
        screenshot("new-cat-welcomed")
        app.buttons["tabCats"].tap()
        XCTAssertTrue(app.staticTexts["3 helping paws"].exists)
    }
    func testPhotoCatRosterAndOrderedLocksPersist() {
        let app=launchFresh()
        app.buttons["tabCats"].tap()
        for id in ["ollie","freddie","eddie","echo","snips","duffy","charlie","sal"] {
            let card=app.otherElements["roster-\(id)"]
            XCTAssertTrue(card.exists)
            XCTAssertTrue(app.scrollViews.firstMatch.frame.contains(card.frame), "\(id)'s full portrait and name should fit in the welcome book")
        }
        screenshot("all-eight-photo-inspired-cats")
        let eddie=app.buttons["welcome-eddie"]
        for _ in 0..<12 {
            if eddie.isHittable { break }
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(eddie.exists)
        XCTAssertFalse(eddie.isEnabled)
        XCTAssertFalse(app.buttons["welcome-echo"].isEnabled)
        screenshot("eddie-and-echo-locked-in-order")
        app.terminate()
        app.launchArguments=["-ui-testing","-staff-unlock-fixture"]
        app.launchIntoCafe()
        app.buttons["tabCats"].tap()
        for _ in 0..<12 {
            if eddie.isHittable { break }
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(eddie.isEnabled)
        XCTAssertFalse(app.buttons["welcome-echo"].isEnabled)
        eddie.tap()
        screenshot("eddie-welcomed-echo-next")
        XCTAssertFalse(app.buttons["welcome-eddie"].exists)
        app.terminate()
        app.launchArguments=["-ui-testing"]
        app.launchIntoCafe()
        XCTAssertTrue(app.staticTexts["3 helping paws"].waitForExistence(timeout:10))
        app.buttons["tabCats"].tap()
        XCTAssertTrue(app.otherElements["roster-eddie"].label.hasSuffix(", welcomed"))
        screenshot("welcomed-cats-restored")
    }
}

@MainActor final class NeighborhoodJourneyTests: XCTestCase {
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, upwards: Bool = true) {
        // Native tap scrolls the exact element into view without overshooting long lists.
        XCTAssertTrue(element.waitForExistence(timeout: 5))
    }
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    private func promote(_ id: String, in app: XCUIApplication) {
        app.buttons["tabManager"].tap()
        let training = app.buttons["manager-train-\(id)"]
        reveal(training,in:app)
        training.tap()
        app.buttons["promote-\(id)"].tap()
        XCTAssertTrue(app.otherElements["managerName"].exists || app.staticTexts["managerName"].exists)
    }
    func testExpansionShowsHelpfulLockedState() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing","-reset-ui-test-save"]
        app.launchIntoCafe()
        app.buttons["tabPlaces"].tap()
        let expand = app.buttons["expand-bookshop"]
        reveal(expand,in:app)
        expand.tap()
        XCTAssertTrue(app.staticTexts["Build 24 neighbourhood goodwill to unlock this spot."].exists)
        capture("expansion-locked-with-guidance")
        app.buttons["OK"].tap()
        XCTAssertTrue(app.staticTexts["900"].exists)
    }
    func testWholeNeighborhoodManagersServiceAndRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing","-reset-ui-test-save","-expansion-fixture"]
        app.launchIntoCafe()
        app.buttons["tabPlaces"].tap()
        reveal(app.buttons["expand-bookshop"],in:app)
        app.buttons["expand-bookshop"].tap()
        reveal(app.buttons["expand-garden"],in:app)
        app.buttons["expand-garden"].tap()
        promote("ollie",in:app)
        capture("home-cat-promoted")
        app.buttons["tabPlaces"].tap()
        reveal(app.buttons["visit-bookshop"],in:app,upwards:false)
        app.buttons["visit-bookshop"].tap()
        app.buttons["tabPlaces"].tap()
        XCTAssertTrue(app.staticTexts["The Reading Nook"].exists)
        capture("reading-nook-cafe")
        app.buttons["tabPlaces"].tap()
        promote("eddie",in:app)
        app.buttons["tabPlaces"].tap()
        reveal(app.buttons["visit-garden"],in:app,upwards:false)
        app.buttons["visit-garden"].tap()
        app.buttons["tabPlaces"].tap()
        XCTAssertTrue(app.staticTexts["Clover Garden"].exists)
        capture("garden-tearoom")
        app.buttons["tabPlaces"].tap()
        promote("snips",in:app)
        reveal(app.buttons["managerChecklist"],in:app)
        app.buttons["managerChecklist"].tap()
        capture("manager-policies-and-checklist")
        app.buttons["openCafe"].tap()
        app.buttons["Service speed 1 times"].tap()
        app.buttons["Service speed 2 times"].tap()
        app.buttons["tabPlaces"].tap()
        let running = app.staticTexts.matching(NSPredicate(format:"label MATCHES 'Open · [1-9][0-9]* visits today'"))
        XCTAssertTrue(running.firstMatch.waitForExistence(timeout:15))
        capture("cafes-running-together")
        reveal(app.buttons["visit-bookshop"],in:app,upwards:false)
        app.buttons["visit-bookshop"].tap()
        app.buttons["Pause service"].tap()
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        XCTAssertTrue(app.buttons["Resume service"].waitForExistence(timeout:10))
        XCTAssertTrue(app.staticTexts["The Reading Nook"].exists)
        capture("neighborhood-restored-paused")
        app.buttons["Resume service"].tap()
        // Speed is a session preference and defaults to 1x after relaunch.
        app.buttons["Service speed 1 times"].tap()
        app.buttons["Service speed 2 times"].tap()
        XCTAssertTrue(app.buttons["nextDay"].waitForExistence(timeout:100))
        app.scrollViews.firstMatch.swipeUp()
        XCTAssertTrue(app.staticTexts["Around the neighbourhood"].exists)
        capture("all-cafes-day-report")
        app.buttons["nextDay"].tap()
        app.buttons["tabManager"].tap()
        reveal(app.buttons["managerChecklist"],in:app)
        app.buttons["managerChecklist"].tap()
        let notebook = app.staticTexts.matching(NSPredicate(format:"label CONTAINS 'portions ordered;'" )).firstMatch
        reveal(notebook,in:app)
        notebook.tap()
        XCTAssertFalse(notebook.label.hasPrefix("0 portions"))
        capture("manager-restocks-next-morning")
    }
}

@MainActor final class CafeOverlayTests: XCTestCase {
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    func testFullScreenCafeStaysBehindPanelsAndCameraCanReset() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save"]
        app.launchIntoCafe()
        let scene = app.otherElements["cafeFloor"]
        XCTAssertTrue(scene.waitForExistence(timeout: 10))
        let original = scene.frame
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThanOrEqual(original.width, window.width * 0.95)
        XCTAssertGreaterThanOrEqual(original.height, window.height * 0.95)
        capture("full-screen-cafe")
        app.buttons["tabPantry"].tap()
        let panel = app.scrollViews.firstMatch
        XCTAssertTrue(panel.exists)
        XCTAssertEqual(scene.frame.width, original.width, accuracy: 1)
        XCTAssertEqual(scene.frame.height, original.height, accuracy: 1)
        XCTAssertTrue(scene.frame.intersects(panel.frame))
        XCTAssertTrue(app.buttons["+5 · 15"].firstMatch.exists)
        capture("pantry-floating-over-cafe")
        app.buttons["Close panel"].tap()
        let scale = max(original.width/500, original.height/310)
        let counter = scene.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
            dx: (original.width-500*scale)/2 + 72*scale,
            dy: (original.height-310*scale)/2 + 126*scale
        ))
        counter.tap()
        XCTAssertTrue(app.staticTexts["Cloud latte"].exists)
        capture("counter-opens-floating-menu")
        app.buttons["Close panel"].tap()
        scene.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
            dx: (original.width-500*scale)/2 + 130*scale,
            dy: (original.height-310*scale)/2 + 148*scale
        )).tap()
        XCTAssertTrue(app.staticTexts["Ollie"].exists)
        capture("cat-opens-floating-team")
        app.buttons["Close panel"].tap()
        scene.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
            dx: (original.width-500*scale)/2 + 96*scale,
            dy: (original.height-310*scale)/2 + 103*scale
        )).tap()
        XCTAssertTrue(app.staticTexts["Coffee beans"].exists)
        capture("jars-open-floating-pantry")
        app.buttons["Close panel"].tap()
        scene.swipeLeft()
        let reset = app.buttons["Reset café view"]
        XCTAssertTrue(reset.waitForExistence(timeout: 5))
        capture("panned-cafe")
        reset.tap()
        XCTAssertFalse(reset.exists)
        scene.pinch(withScale: 1.2, velocity: 1)
        XCTAssertTrue(reset.waitForExistence(timeout: 5))
        capture("zoomed-cafe")
        reset.tap()
        XCTAssertFalse(reset.exists)
    }
}
