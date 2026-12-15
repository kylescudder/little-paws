import XCTest
@testable import AppUnderTest

final class NeighbourTests: XCTestCase {
    func testNoTableVisitLeavesStaffStationsFreeAndDoesNotReplayAMissedRegular() throws {
        var world = Neighborhood()
        world.activeGame.furniture.removeAll { $0.item.category == .tables }
        world.activeGame.menu.removeAll { $0.id != "tea" }
        world.activeGame.stock = [.init(ingredient: "tea", quantity: 3, expires: 2, quality: 1)]
        XCTAssertNil(world.openDay())
        world.advance(40)
        let cafe = world.locations[0]
        let game = cafe.state
        XCTAssertEqual(game.report.served, 3)
        // Five opening pairs want tea; the three cups go to the first guests.
        XCTAssertEqual(game.report.missed, 7)
        XCTAssertEqual(cafe.neighbourTables.count, 2)
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .clear,
                               neighbours: cafe.neighbourReservations)
        for table in cafe.neighbourTables {
            XCTAssertFalse(plan.stations.contains { $0.tile == .init(column: table.column, row: table.row) })
        }
        // Walk-ins who find the tea gone still leave without a tray, but the
        // regular has their own portrait and is never replayed as an extra guest.
        let late = (game.serviceBatches ?? []).filter { $0.tick >= 32 }
        XCTAssertTrue(late.contains { $0.neighbourServed == false })
        for batch in late {
            let walkIns = batch.missed - (batch.neighbourServed == false ? 1 : 0)
            let shown = plan.visits.filter { $0.batch == batch }
            XCTAssertEqual(shown.count, walkIns > 0 ? 1 : 0)
            XCTAssertTrue(shown.allSatisfy { $0.server == nil })
        }
        XCTAssertNil(cafe.page(for: .basil).lastOrder)
    }

    func testRegularsShareTheSameMasteryPairingAndSignatureRules() throws {
        var world = Neighborhood()
        world.activeGame.menu.append(.init(id: "cake", name: "Berry slice", price: 23))
        world.activeGame.recipeBook = RecipeBook(practice: ["tea": 15, "cake": 15], signature: "tea")
        // The opening pantry carries only two berry portions; stock enough for the pairing.
        world.activeGame.stock.append(.init(ingredient: "berries", quantity: 10, expires: 3, quality: 1))
        XCTAssertNil(world.openDay())
        world.advance(39)
        let before = world.activeGame
        world.advance(1)
        let after = world.activeGame
        XCTAssertEqual(world.locations[0].page(for: .basil).lastRecipe, "tea")
        XCTAssertEqual(after.practice(of: "tea"), before.practice(of: "tea") + 1)
        XCTAssertEqual(after.practice(of: "cake"), before.practice(of: "cake") + 1)
        XCTAssertEqual(after.report.served, before.report.served + 2)
        XCTAssertEqual(after.report.pairings, (before.report.pairings ?? 0) + 1)
        XCTAssertEqual(after.report.revenue - before.report.revenue, 10 + 24 + 15)
        XCTAssertEqual(after.reputation - before.reputation, 4)
    }

    func testRegularSalesDoNotReplayAsExtraGuestsOrOccupyTheSameTable() throws {
        var world = Neighborhood()
        XCTAssertNil(world.openDay())
        world.advance(8)
        XCTAssertEqual(world.coins, 918, "The opening pair still has tea")
        world.advance(24)
        world = try JSONDecoder().decode(Neighborhood.self, from: JSONEncoder().encode(world))
        let cafe = world.locations[0]
        let game = cafe.state
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .rain,
                               neighbours: cafe.neighbourReservations)
        let batch = try XCTUnwrap(game.serviceBatches?.last)
        XCTAssertEqual(batch.served, 2)
        XCTAssertEqual(cafe.page(for: .hazel).lastRecipe, "latte")
        let walkIns = plan.visits.filter { $0.batch.tick == 32 }
        XCTAssertEqual(walkIns.count, 1)
        XCTAssertEqual(walkIns.first?.batch.recipeID, "tea")
        XCTAssertFalse(plan.visits.contains { $0.batch.tick >= 24 && $0.table == .init(column: 2, row: 2) })
        XCTAssertEqual(game.practice(of: "latte"), 3)
        XCTAssertEqual(game.practice(of: "tea"), 3)
    }

    func testHazelsUsualUsesAnExistingOrderAndThePlayersMenu() {
        var world = Neighborhood()
        world.activeGame.menu[0].name = "Mist over the mill"
        world.activeGame.menu[0].price = 17
        XCTAssertNil(world.openDay())
        world.advance(24)
        let before = world.activeGame
        world.advance(8)
        let cafe = world.locations[0]
        XCTAssertEqual(cafe.state.report.served - before.report.served, 2)
        XCTAssertEqual(cafe.state.report.revenue - before.report.revenue, 17 + 9)
        XCTAssertEqual(cafe.state.quantity("beans"), before.quantity("beans") - 1)
        XCTAssertEqual(cafe.state.quantity("tea"), before.quantity("tea") - 1)
        XCTAssertEqual(cafe.page(for: .hazel).lastOrder, "Mist over the mill")
        XCTAssertEqual(cafe.seatedNeighbours, [.hazel])
    }
}

extension NeighbourTests {
    func testGuestsRotateAndCelebrateOnlyOnOpenCafeDays() throws {
        var world = Neighborhood()
        for (day, visitor) in [Neighbour.basil, .fern, .sable, .otters, .lark].enumerated() {
            XCTAssertEqual(world.locations[0].todaysNeighbours, [.hazel, visitor])
            world.activeGame.stock = GameState().stock.map {
                var batch = $0
                batch.expires += day
                return batch
            }
            XCTAssertNil(world.openDay())
            world.advance(100)
            XCTAssertEqual(world.locations[0].seatedNeighbours, [.hazel, visitor])
            world.advance(200)
            XCTAssertEqual(world.locations[0].page(for: visitor).visits, 1)
            world.nextDay()
        }
        let cafe = try JSONDecoder().decode(Neighborhood.self, from: JSONEncoder().encode(world)).locations[0]
        XCTAssertEqual(cafe.page(for: .hazel).visits, 5)
        XCTAssertEqual(cafe.page(for: .hazel).birthdayDay, 4)
        XCTAssertEqual(cafe.page(for: .hazel).gifts, ["gallery-trio"])
        XCTAssertEqual(cafe.todaysNeighbours, [.hazel, .basil])
        XCTAssertTrue(cafe.seatedNeighbours.isEmpty)
        XCTAssertEqual(Neighbour.otters.birthday(on: 39), "Dot")
        XCTAssertEqual(Neighbour.otters.birthday(on: 24), "Fig")
    }
}

extension NeighbourTests {
    @MainActor
    func testAnOldFriendCanChooseLateAndReceiveOneNewKeepsake() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        var old = Neighborhood()
        old.locations[0].regularVisits = 11
        old.locations[0].regularGiftGiven = true
        old.activeGame.furniture.append(.init(furnitureID: "gallery-trio", column: 2, row: 0))
        old.activeGame.journal = ["Our old street"]
        try JSONEncoder().encode(old).write(to: url)
        let store = GameStore(saveURL: url)
        XCTAssertFalse(store.neighborhood.locations[0].page(for: .hazel).gifts.isEmpty)
        store.open()
        store.neighborhood.advance(300)
        store.nextDay()
        XCTAssertTrue(store.location.page(for: .hazel).canAnswer)
        store.manage { $0.answer(.hazel, with: .second) }
        XCTAssertNil(store.message)
        XCTAssertNotNil(store.neighborhood.answer(.hazel, with: .first))
        let resumed = GameStore(saveURL: url)
        XCTAssertEqual(resumed.location.page(for: .hazel).choice, .second)
        for _ in 0..<3 {
            resumed.game.stock = GameState().stock.map {
                var batch = $0
                batch.expires += resumed.game.day
                return batch
            }
            resumed.open()
            resumed.neighborhood.advance(300)
            resumed.nextDay()
        }
        let saved = GameStore(saveURL: url)
        let page = saved.location.page(for: .hazel)
        XCTAssertEqual(page.visits, 15)
        XCTAssertEqual(page.gifts, ["gallery-trio", "noticeboard"])
        XCTAssertEqual(saved.game.owned["noticeboard"], 1)
        XCTAssertNil(saved.game.owned["gallery-trio"])
        XCTAssertEqual(saved.game.furniture.last?.furnitureID, "gallery-trio")
        XCTAssertTrue(saved.game.journal.contains("Our old street"))
        XCTAssertTrue(page.memories.contains { $0.text.contains("lost mittens") })
    }
}

extension NeighbourTests {
    func testChoiceChangesTheTableOnReturnAndDoesNotBlockAutomaticKindness() throws {
        var world = Neighborhood()
        XCTAssertNotNil(world.answer(.hazel, with: .first))
        XCTAssertNotNil(world.answer(.pippin, with: .first))
        world.locations[0].regularVisits = 2
        XCTAssertNil(world.openDay())
        world.advance(100)
        XCTAssertEqual(world.activeGame.event?.neighbourID, "hazel")
        XCTAssertEqual(world.locations[0].neighbourTables.first?.column, 2)
        world.advance(30)
        XCTAssertNil(world.activeGame.event)
        XCTAssertNil(world.answer(.hazel, with: .first))
        world.advance(170)
        world.nextDay()
        world.activeGame.stock = GameState().stock
        XCTAssertNil(world.openDay())
        world.advance(100)
        let tables = world.locations[0].neighbourTables
        XCTAssertEqual(tables.first?.column, 5)
        XCTAssertEqual(tables.first?.row, 2)
        XCTAssertEqual(tables.last?.row, 4)
    }
}

extension NeighbourTests {
    func testCardWaitsForAnOpenBirthdayAndCannotBeSentTwice() throws {
        var world = Neighborhood()
        XCTAssertNotNil(world.signCard(for: .hazel))
        world.locations[0].regularVisits = 1
        world.activeGame.day = 4
        world.activeGame.reputation = 60
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.visit("bookshop"))
        let purse = world.coins
        XCTAssertNil(world.signCard(for: .hazel))
        XCTAssertNotNil(world.signCard(for: .hazel))
        XCTAssertEqual(world.coins, purse)
        XCTAssertNil(world.openDay())
        world.advance(300)
        XCTAssertEqual(world.locations[0].regularVisits, 1)
        XCTAssertTrue(world.locations[0].page(for: .hazel).cardSigned)
        XCTAssertNil(world.locations[0].page(for: .hazel).birthdayDay)
        world.nextDay()
        XCTAssertNil(world.visit("home"))
        world.activeGame.day = 34
        world.activeGame.staff[0].resting = false
        world.activeGame.menu.removeAll { $0.id != "tea" }
        world.activeGame.stock = [.init(ingredient: "tea", quantity: 5, expires: 35, quality: 1)]
        XCTAssertNil(world.openDay())
        world.advance(100)
        world = try JSONDecoder().decode(Neighborhood.self, from: JSONEncoder().encode(world))
        world.advance(200)
        let page = world.locations[0].page(for: .hazel)
        XCTAssertFalse(page.cardSigned)
        XCTAssertEqual(page.birthdayDay, 34)
        XCTAssertEqual(page.lastCardDay, 34)
        XCTAssertEqual(page.lastOrder, "Garden tea")
    }
}

extension NeighbourTests {
    func testEveryStoryHasTwoDistinctPayoffsAndPreservesTheRoom() throws {
        for guest in Neighbour.allCases {
            var rewards = Set<String>()
            for reply in [StoryChoice.first, .second] {
                var world = Neighborhood()
                world.coins = 5000
                world.activeGame.reputation = 100
                if guest.cafeID != "home" {
                    XCTAssertNil(world.expand(guest.cafeID))
                    XCTAssertNil(world.visit(guest.cafeID))
                }
                let furniture = world.activeGame.furniture.map(\.id)
                let index = world.activeIndex
                var seen = 0
                while seen < 6 && world.activeGame.day <= 30 {
                    world.activeGame.stock = [.init(ingredient: "tea", quantity: 80, expires: 32, quality: 1)]
                    world.activeGame.menu.removeAll { $0.id != "tea" }
                    XCTAssertNil(world.openDay())
                    world.advance(300)
                    seen = world.locations[index].page(for: guest).visits
                    if seen == 2 && world.locations[index].page(for: guest).canAnswer {
                        XCTAssertNil(world.answer(guest, with: reply))
                    }
                    world.nextDay()
                }
                let page = world.locations[index].page(for: guest)
                XCTAssertTrue(page.finished, guest.name)
                let gift = try XCTUnwrap(page.gifts.last)
                XCTAssertNotEqual(gift, "gallery-trio")
                XCTAssertEqual(Furniture.find(gift).id, gift)
                XCTAssertEqual(world.activeGame.owned[gift], 1)
                XCTAssertEqual(page.gifts.count, guest == world.locations[index].resident ? 2 : 1)
                XCTAssertEqual(world.activeGame.furniture.map(\.id), furniture)
                XCTAssertTrue(world.locations.filter { $0.id != guest.cafeID }.allSatisfy { $0.regularVisits == 0 })
                rewards.insert(gift)
            }
            XCTAssertEqual(rewards.count, 2, guest.name)
        }
    }
}
