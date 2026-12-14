import XCTest

@MainActor final class CatBondJourneyTests: XCTestCase {
    func testTransferredCatKeepsFriendsButOnlyInvitesCurrentTeam() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-expansion-fixture"]
        app.launchIntoCafe()
        app.buttons["tabCats"].tap()
        app.buttons["cat-time"].tap()
        app.buttons["Pet Ollie"].tap()
        app.buttons["Ribbon"].tap()
        app.buttons["cat-talent"].tap()
        app.buttons["invite-freddie"].tap()
        app.buttons["Back to team"].tap()
        app.buttons["tabPlaces"].tap()
        app.buttons["expand-bookshop"].tap()
        app.buttons["Move to…"].firstMatch.tap()
        app.buttons["The Reading Nook"].tap()
        app.buttons["visit-bookshop"].tap()
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        XCTAssertTrue(app.staticTexts["The Reading Nook"].waitForExistence(timeout: 5))
        app.buttons["tabCats"].tap()
        app.buttons["cat-time"].tap()
        app.buttons["choose-ollie"].tap()
        XCTAssertTrue(app.staticTexts["Birthday · Day 3"].exists)
        app.buttons["cat-talent"].tap()
        XCTAssertTrue(app.buttons["invite-echo"].exists)
        XCTAssertFalse(app.buttons["invite-freddie"].exists)
        app.buttons["Back"].tap()
        app.buttons["Memories"].tap()
        XCTAssertTrue(app.staticTexts["Friends · Freddie"].exists)
        app.buttons["replay-host-freddie"].tap()
        XCTAssertTrue(app.staticTexts["cat-reaction"].label.contains("Freddie"))
        capture("shared-seat-after-transfer")
        app.buttons["Back to team"].tap()
        app.buttons["openCafe"].tap()
        app.buttons["Pause service"].tap()
        if !app.buttons["Close panel"].exists { app.buttons["tabCats"].tap() }
        XCTAssertTrue(app.otherElements["roster-ollie"].exists)
        XCTAssertFalse(app.buttons["cat-time"].exists)
        XCTAssertTrue(app.buttons["Resume service"].exists)
        capture("team-during-paused-service")
    }

    func testQuietMomentsUnlockSharedSeatAndBothCatsRememberAfterRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-reset-ui-test-save", "-reduce-motion-fixture"]
        app.launchIntoCafe()
        app.buttons["tabCats"].tap()
        let together = app.buttons["cat-time"]
        XCTAssertTrue(together.waitForExistence(timeout: 5))
        together.tap()
        let reaction = app.staticTexts["cat-reaction"]
        XCTAssertFalse(app.buttons["cat-talent"].exists)
        app.buttons["Jingle bell"].tap()
        XCTAssertTrue(reaction.label.contains("passes"))
        capture("ollie-passes-on-bell")
        app.buttons["Pet"].tap()
        XCTAssertTrue(reaction.label.contains("palm"))
        XCTAssertFalse(app.buttons["cat-talent"].exists)
        app.buttons["Sit quietly"].tap()
        XCTAssertTrue(reaction.label.contains("sunny seat"))
        capture("ollie-sunny-seat")
        app.buttons["cat-talent"].tap()
        app.buttons["invite-freddie"].tap()
        XCTAssertTrue(reaction.label.contains("Freddie"))
        capture("ollie-and-freddie")
        app.buttons["choose-freddie"].tap()
        XCTAssertTrue(app.staticTexts["Birthday · Day 6"].exists)
        app.buttons["Chicken"].tap()
        XCTAssertTrue(reaction.label.contains("favourite"))
        app.buttons["Sit quietly"].tap()
        XCTAssertTrue(reaction.label.contains("mixing bowl"))
        capture("freddie-mixing-bowl")
        app.buttons["Back to team"].tap()
        app.buttons["Close panel"].tap()
        XCTAssertTrue(app.staticTexts["900"].exists)
        app.terminate()
        app.launchArguments = ["-ui-testing"]
        app.launchIntoCafe()
        app.buttons["tabCats"].tap()
        together.tap()
        XCTAssertTrue(app.buttons["cat-talent"].waitForExistence(timeout: 5))
        app.buttons["Memories"].tap()
        let shared = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'warmest spot is for Freddie'"))
        XCTAssertTrue(shared.firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'On a wet opening morning'")).firstMatch.exists)
        capture("ollie-story-restored")
        app.buttons["choose-freddie"].tap()
        app.buttons["Memories"].tap()
        XCTAssertTrue(shared.firstMatch.exists)
        app.buttons["replay-guest-ollie"].tap()
        XCTAssertTrue(reaction.label.contains("warmest spot is for Freddie"))
        capture("freddie-keepsakes-restored")
    }

    private func capture(_ name: String) {
        let photo = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        photo.name = name
        photo.lifetime = .keepAlways
        add(photo)
    }
}
