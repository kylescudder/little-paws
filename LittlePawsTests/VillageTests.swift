import XCTest
@testable import AppUnderTest

final class VillageTests: XCTestCase {
    func testLibraryUsesSurplusOnceAndChargesTheSponsoringCafe() {
        var world = Neighborhood()
        XCTAssertNotNil(world.restore(.library))
        world.locations[0].state.reputation = 80
        world.coins = 2000
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.visit("bookshop"))
        world.coins = 699
        XCTAssertNotNil(world.restore(.library))
        XCTAssertEqual(world.coins, 699)
        XCTAssertEqual(world.activeGame.report.investments, 0)
        world.coins = 700
        XCTAssertNil(world.restore(.library))
        XCTAssertEqual(world.activeGame.coins, 200)
        XCTAssertEqual(world.activeGame.report.investments, 500)
        XCTAssertEqual(world.locations[0].state.report.investments, 700)
        XCTAssertNotNil(world.restore(.library))
        XCTAssertEqual(world.coins, 200)
        XCTAssertEqual(world.restoredDay(.library), 1)
        XCTAssertEqual(world.sponsorName(for: .library), "The Reading Nook")
        XCTAssertNotNil(world.stampDay(Achievement.all.first { $0.id == "village.library" }!))
    }

    func testRepairsWaitForPreparationAndKeepPayrollInThePurse() {
        var world = Neighborhood()
        world.locations[0].state.reputation = 40
        world.coins = 5000
        XCTAssertNil(world.openDay())
        XCTAssertEqual(world.restore(.library), "Plan repairs before opening for the day.")
        XCTAssertNil(world.restoredDay(.library))
        world.advance(GameState.dayLength)
        world.nextDay()
        // A large team raises the reserve above the 200-coin floor.
        for index in world.locations[0].state.staff.indices { world.locations[0].state.staff[index].payBand = 40 }
        let reserve = world.villageReserve
        XCTAssertGreaterThan(reserve, 200)
        world.coins = 500 + reserve - 1
        XCTAssertNotNil(world.restore(.library))
        XCTAssertEqual(world.coins, 500 + reserve - 1)
        world.coins = 500 + reserve
        XCTAssertNil(world.restore(.library))
        XCTAssertEqual(world.coins, reserve)
        XCTAssertEqual(world.restorationProblem(.garden), "The neighbours will ask at 120 goodwill (\(world.goodwill) so far).")
    }

    func testPostcardBringsAVisitorWhoWaitsWithoutADeadline() throws {
        var world = Neighborhood()
        world.locations[0].state.reputation = 40
        XCTAssertNotNil(world.visitLandmark(.library))
        XCTAssertNil(world.restore(.library))
        XCTAssertNotNil(world.meetVisitor(.library))
        XCTAssertNil(world.visitLandmark(.library))
        XCTAssertEqual(world.mail.map(\.id), ["card.library"])
        XCTAssertEqual(world.visitorDay(.library), 3)
        XCTAssertNil(world.openDay())
        world.advance(GameState.dayLength)
        world.nextDay()
        XCTAssertNil(world.visitLandmark(.library))
        XCTAssertEqual(world.outings(.library), 2)
        XCTAssertNil(world.visitLandmark(.library))
        XCTAssertEqual(world.outings(.library), 2, "A day counts once")
        XCTAssertEqual(world.visitorDay(.library), 3)
        XCTAssertNotNil(world.meetVisitor(.library))
        world = try JSONDecoder().decode(Neighborhood.self, from: JSONEncoder().encode(world))
        world.locations[0].state.day = 50
        XCTAssertTrue(world.visitorWaiting(.library))
        let shelves = world.locations[0].state.owned["bookshelf", default: 0]
        XCTAssertNil(world.meetVisitor(.library))
        XCTAssertNotNil(world.meetVisitor(.library))
        XCTAssertEqual(world.locations[0].state.owned["bookshelf", default: 0], shelves + 1)
        XCTAssertEqual(world.mail.map(\.id), ["guest.library", "card.library"])
        XCTAssertEqual(world.mail.map(\.day), [50, 1])
        XCTAssertEqual(world.unreadMail, 2)
        world.openMail("guest.library")
        world.openMail("guest.library")
        XCTAssertEqual(world.unreadMail, 1)
    }

    func testStampsAndGiftsArriveOnceAtClosing() {
        var world = Neighborhood()
        world.locations[0].state.day = 30
        world.locations[0].state.stock = GameState().stock.map { var batch = $0; batch.expires += 30; return batch }
        world.locations[0].state.report = DayReport(day: 30)
        XCTAssertNil(world.openDay())
        world.advance(GameState.dayLength)
        let rugs = world.locations[0].state.owned["round-rug", default: 0]
        XCTAssertEqual(rugs, 1)
        XCTAssertEqual(world.village?.stamps["days.10"], 30)
        XCTAssertEqual(world.village?.stamps["days.30"], 30)
        XCTAssertNil(world.village?.stamps["days.100"])
        XCTAssertTrue(world.milestones.contains("first-week"))
        XCTAssertEqual(world.mail.map(\.id), ["thanks.first-week"])
        let journal = world.locations[0].state.journal
        XCTAssertTrue(world.recordVillageProgress().isEmpty)
        XCTAssertEqual(world.locations[0].state.journal, journal, "Stamps never crowd the café journal")
        XCTAssertEqual(world.stampsToday.map(\.id), ["days.10", "days.30"])
        world.nextDay()
        world.locations[0].state.stock = GameState().stock.map { var batch = $0; batch.expires += 31; return batch }
        XCTAssertNil(world.openDay())
        world.advance(GameState.dayLength)
        XCTAssertEqual(world.locations[0].state.owned["round-rug", default: 0], 1)
        XCTAssertEqual(world.village?.stamps["days.30"], 30)
        XCTAssertEqual(world.mail.count, 1)
    }

    func testAchievementsReadOtherSystemsWithoutKeepingCounters() {
        var world = Neighborhood()
        XCTAssertEqual(Set(Achievement.all.map(\.id)).count, Achievement.all.count)
        for achievement in Achievement.all {
            if let gift = achievement.gift { XCTAssertEqual(Furniture.find(gift).id, gift) }
        }
        for place in VillagePlace.allCases { XCTAssertEqual(Furniture.find(place.story.gift).id, place.story.gift) }
        let book = Achievement.all.first { $0.id == "cats.all" }!
        XCTAssertEqual(book.progress(world).done, 2)
        world.locations[0].state.staff = CatStaff.candidates
        XCTAssertTrue(book.isComplete(in: world))
        let grow = Achievement.all.first { $0.id == "rooms.grow" }!
        XCTAssertFalse(grow.isComplete(in: world))
        world.locations[0].state.extraPlots = [world.locations[0].state.buyablePlots[0]]
        XCTAssertTrue(grow.isComplete(in: world))
    }

    func testGazettePrintsRealProgress() {
        var world = Neighborhood()
        world.locations[0].state.reputation = 40
        XCTAssertEqual(world.gazette(season: .summer).headline, "A quiet morning on Paw Lane")
        XCTAssertNil(world.openDay())
        world.advance(GameState.dayLength)
        let served = world.locations[0].state.report.served
        world.nextDay()
        let morning = world.gazette(season: .summer)
        XCTAssertEqual(morning.edition, 2)
        if served > 0 { XCTAssertEqual(morning.headline, "\(served) happy visits yesterday") }
        XCTAssertTrue(morning.columns.contains { $0.id == "cafes" && $0.body.contains("\(served) visits") })
        XCTAssertTrue(morning.columns.contains { $0.id == "fund" && $0.body.contains("Lantern Library needs 500 coins") })
        world.coins = 2000
        XCTAssertNil(world.restore(.library))
        let edition = world.gazette(season: .summer)
        XCTAssertEqual(edition.headline, "Books out of tins, back on shelves")
        XCTAssertTrue(edition.standfirst.contains("Little Paws"))
        XCTAssertEqual(edition.headline, world.gazette(season: .summer).headline, "Reading changes nothing")
    }
}

@MainActor final class VillageMigrationTests: XCTestCase {
    func testOlderRecordsDecodeWithEmptyNewFields() throws {
        let records = try JSONDecoder().decode(VillageRecords.self, from: Data(#"{"restored":{"library":3}}"#.utf8))
        XCTAssertEqual(records.restored, ["library": 3])
        XCTAssertTrue(records.stamps.isEmpty)
        XCTAssertTrue(records.opened.isEmpty)
    }

    func testExistingSaveCollectsEarnedStampsOnceAndKeepsCustomisations() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".json")
        defer { try? FileManager.default.removeItem(at: url) }
        var world = Neighborhood()
        world.locations[0].state.day = 31
        world.locations[0].state.cafeName = "Whisker Corner"
        world.locations[0].state.owned = ["round-rug": 2]
        world.milestones = ["first-week"]
        let original = world.locations[0].state.furniture.map(\.id)
        // A save from before the village has no "village" key at all.
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(world)) as? [String: Any])
        json["village"] = nil
        try JSONSerialization.data(withJSONObject: json).write(to: url)

        let store = GameStore(saveURL: url)
        XCTAssertNil(store.saveWarning)
        XCTAssertEqual(store.neighborhood.village?.stamps["days.30"], 31)
        XCTAssertEqual(store.neighborhood.mail.map(\.id), ["thanks.first-week"])
        XCTAssertEqual(store.game.owned["round-rug"], 3)
        XCTAssertEqual(store.game.cafeName, "Whisker Corner")
        XCTAssertEqual(store.game.furniture.map(\.id), original)
        XCTAssertEqual(store.neighborhood.coins, 900, "Stamps never move coins")
        store.save()

        let reloaded = GameStore(saveURL: url)
        XCTAssertEqual(reloaded.game.owned["round-rug"], 3)
        XCTAssertEqual(reloaded.neighborhood.village, store.neighborhood.village)
    }
}
