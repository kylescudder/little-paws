import XCTest
@testable import AppUnderTest

final class CelebrationTests: XCTestCase {
    /// Restock and give everyone a shift, as a player would each morning, then run a whole day.
    private func runDay(_ world: inout Neighborhood) {
        for i in world.locations.indices {
            let day = world.locations[i].state.day
            world.locations[i].state.stock = Ingredient.all.map { StockBatch(ingredient: $0.id, quantity: 14, expires: day + $0.shelfLife, quality: 1) }
            for c in world.locations[i].state.staff.indices { world.locations[i].state.staff[c].resting = false }
        }
        XCTAssertNil(world.openDay())
        world.advance(GameState.dayLength)
        XCTAssertEqual(world.phase, .review)
    }

    func testAgendaFollowsLocalSeasonSavedRainAndCafeDaysWithoutAdvancingThem() {
        var world = Neighborhood()
        world.weather = CafeWeather(kind: .rain, daysRemaining: 2)
        let spring = world.invitations(season: .spring)
        XCTAssertEqual(spring.first?.id, "blossom")
        XCTAssertEqual(spring.first { $0.id == "poetry" }?.nextDay, 1)
        XCTAssertEqual(spring.first { $0.id == "books" }?.nextDay, 2)
        XCTAssertEqual(spring.first { $0.id == "birthday.ollie" }?.nextDay, 3)
        XCTAssertEqual(spring.first { $0.id == "birthday.ollie" }?.title, "Ollie’s birthday")
        XCTAssertEqual(spring.first { $0.id == "neighbour.hazel" }?.title, "Hazel’s birthday")
        XCTAssertEqual(spring.first { $0.id == "neighbour.hazel" }?.nextDay, 4, "Same date as the friendship scrapbook")
        XCTAssertEqual(spring.first { $0.id == "neighbour.otters.fig" }?.nextDay, 24)
        XCTAssertNil(spring.first { $0.id == "neighbour.pippin" }, "Pippin's birthday belongs to the reading café")
        XCTAssertEqual(spring.first { $0.id == "anniversary.home" }?.nextDay, 29)
        XCTAssertNil(spring.first { $0.id == "christmas" }?.nextDay, "Out of season stays available, undated")
        XCTAssertEqual(world.invitations(season: .winter).first?.id, "christmas")
        XCTAssertEqual(world.invitations(season: .summer).first?.id, "garden")
        XCTAssertEqual(world.invitations(season: .autumn).first?.id, "market")
        XCTAssertEqual(Set(spring.map(\.kind)), Set(Invitation.Kind.allCases))
        XCTAssertEqual(world.weather?.daysRemaining, 2)
        XCTAssertEqual(world.activeGame.day, 1)
        XCTAssertEqual(world.phase, .preparation)
    }

    func testWeeklyDatesRollForwardAndEveryKindHasStoriesAndColours() {
        var world = Neighborhood()
        world.locations[0].state.day = 10
        let list = world.invitations(season: .summer)
        XCTAssertEqual(list.first { $0.id == "books" }?.nextDay, 16)
        XCTAssertEqual(list.first { $0.id == "tea" }?.nextDay, 11)
        XCTAssertEqual(list.first { $0.id == "baking" }?.nextDay, 13)
        for kind in Invitation.Kind.allCases {
            XCTAssertFalse(kind.theme.stories.isEmpty)
            XCTAssertFalse(kind.theme.colors.isEmpty)
            if let gift = kind.theme.keepsake { XCTAssertEqual(Furniture.find(gift).id, gift) }
        }
        XCTAssertEqual(Invitation.Kind.baking.specials(in: world.activeGame).map(\.id), ["bun"])
    }

    func testGarlandsColourCafésExpandedToTheLeft() {
        for kind in Invitation.Kind.allCases {
            let theme = kind.theme
            for column in -4...12 {
                for flag in 0..<4 { XCTAssertTrue(theme.colors.contains(theme.garlandColor(column: column, flag: flag))) }
            }
        }
        XCTAssertEqual(Invitation.Kind.christmas.theme.garlandColor(column: -2, flag: 0), "E7C46A")
    }

    func testChristmasMenuUsesOneNormalSaleAndKeepsThePlayersRoomAndRegularVisit() throws {
        var world = Neighborhood()
        world.activeGame.menu[2].name = "Marigold"
        let room = world.activeGame.furniture.map(\.id)
        XCTAssertNotNil(world.book("christmas", day: 1, recipeID: "missing", decorations: true))
        XCTAssertNil(world.book("christmas", day: 1, recipeID: "tea", decorations: true))
        XCTAssertNotNil(world.book("books", day: 2, recipeID: nil, decorations: false), "One plan at a time")
        XCTAssertNotNil(world.locations[0].decorationsUp)
        XCTAssertNil(world.openDay())
        XCTAssertNotNil(world.cancelBooking())
        world.advance(59)
        var ordinary = Neighborhood()
        XCTAssertNil(ordinary.openDay())
        ordinary.advance(60)
        world.advance(1)
        XCTAssertEqual(world.coins, ordinary.coins + 9)
        XCTAssertEqual(world.activeGame.quantity("tea"), ordinary.activeGame.quantity("tea") - 1)
        XCTAssertEqual(world.activeGame.report.served, ordinary.activeGame.report.served + 1)
        XCTAssertTrue(world.activeGame.journal[0].contains("Holly & spice · Marigold"))
        world.advance(40)
        XCTAssertEqual(world.activeGame.event?.title, "Hazel", "The neighbour visit still happens")
        world.advance(200)
        XCTAssertEqual(world.phase, .review)
        let card = try XCTUnwrap(world.locations[0].keepsakes?.first)
        XCTAssertTrue(card.story.contains("Marigold"))
        XCTAssertEqual(card.gift, "Bunting")
        XCTAssertEqual(world.locations[0].celebratedToday?.id, "christmas")
        XCTAssertEqual(world.activeGame.owned["bunting"], 1)
        XCTAssertEqual(world.locations[0].regularVisits, 1)
        XCTAssertNotNil(world.locations[0].decorationsUp, "Garlands stay up for the evening report")
        XCTAssertEqual(world.activeGame.furniture.map(\.id), room)
        XCTAssertEqual(world.activeGame.menu[2].name, "Marigold")
        world.nextDay(season: .winter)
        XCTAssertNil(world.locations[0].booking)
        XCTAssertNil(world.locations[0].decorationsUp)
        XCTAssertEqual(world.activeGame.furniture.map(\.id), room)
    }

    func testQuietDayKeepsThePlanAndReplaysAddStoriesNotRewards() throws {
        var world = Neighborhood()
        world.coins = 4000
        world.locations[0].state.reputation = 80
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.visit("bookshop"))
        XCTAssertNil(world.book("books", day: 1, recipeID: "latte", decorations: true))
        XCTAssertNil(world.visit("home"))
        runDay(&world)
        XCTAssertFalse(world.locations[1].operating)
        XCTAssertEqual(world.locations[1].booking?.hosted, false, "A quiet day is not a missed reward")
        world.nextDay()
        XCTAssertTrue(world.locations[1].state.journal[0].contains("still planned"))
        XCTAssertNil(world.visit("bookshop"))
        runDay(&world)
        let first = try XCTUnwrap(world.locations[1].keepsakes?.first)
        XCTAssertEqual(first.times, 1)
        XCTAssertEqual(first.gift, "Noticeboard")
        XCTAssertEqual(world.locations[1].state.owned["noticeboard"], 1)
        XCTAssertNil(world.locations[0].keepsakes, "Each café keeps its own album")
        world.nextDay()

        let coinsBefore = world.coins
        XCTAssertNil(world.book("books", day: world.activeGame.day, recipeID: nil, decorations: false))
        XCTAssertEqual(world.coins, coinsBefore, "Planning is free")
        runDay(&world)
        let album = try XCTUnwrap(world.locations[1].keepsakes)
        XCTAssertEqual(album.count, 1)
        XCTAssertEqual(album[0].times, 2)
        XCTAssertNil(album[0].gift)
        XCTAssertNotEqual(album[0].story, first.story)
        XCTAssertEqual(world.locations[1].state.owned["noticeboard"], 1)
        XCTAssertNil(world.locations[1].decorationsUp)
    }

    func testMorningNoticesAreGentleAndCancellingIsFree() {
        var world = Neighborhood()
        XCTAssertNil(world.book("tea", day: 4, recipeID: nil, decorations: true))
        XCTAssertNil(world.locations[0].plannedToday)
        XCTAssertNil(world.cancelBooking())
        XCTAssertNil(world.locations[0].booking)
        XCTAssertNil(world.book("tea", day: 3, recipeID: "tea", decorations: true))
        XCTAssertNotNil(world.book("garden", day: 40, recipeID: nil, decorations: true))
        runDay(&world)
        world.nextDay()
        XCTAssertTrue(world.activeGame.journal[0].hasPrefix("Tomorrow: Afternoon tea"))
        XCTAssertNil(world.locations[0].plannedToday)
        runDay(&world)
        world.nextDay()
        XCTAssertTrue(world.activeGame.journal[0].hasPrefix("Today: Afternoon tea"))
        XCTAssertNotNil(world.locations[0].plannedToday)
    }

    @MainActor func testPlansAndAlbumSurviveSavesAndOlderSavesLoadWithoutThem() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = GameStore(saveURL: url)
        store.manage { $0.book("books", day: 2, recipeID: "latte", decorations: true) }
        store.manage { world in
            world.locations[0].keepsakes = [.init(id: "christmas", kind: .christmas, title: "Christmas café", day: 1, story: "Stars.", gift: "Bunting")]
            return nil
        }
        let loaded = GameStore(saveURL: url)
        XCTAssertEqual(loaded.location.booking?.id, "books")
        XCTAssertEqual(loaded.location.booking?.recipeID, "latte")
        XCTAssertEqual(loaded.location.keepsakes?.first?.gift, "Bunting")

        // A version-2 save written before the calendar existed.
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var cafes = try XCTUnwrap(json["locations"] as? [[String: Any]])
        for i in cafes.indices { cafes[i]["booking"] = nil; cafes[i]["keepsakes"] = nil; cafes[i]["openingDay"] = nil }
        json["locations"] = cafes
        try JSONSerialization.data(withJSONObject: json).write(to: url)
        let older = GameStore(saveURL: url)
        XCTAssertNil(older.saveWarning)
        XCTAssertNil(older.location.booking)
        XCTAssertNil(older.location.keepsakes)
        XCTAssertEqual(older.neighborhood.invitations(season: .summer).first { $0.id == "anniversary.home" }?.nextDay, 29)
    }
}
