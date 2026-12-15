import XCTest
@testable import AppUnderTest

final class PlanningTests: XCTestCase {
    func testFirstMorningNeedsNoShoppingAndServesUntilClosing() {
        var game = GameState()
        XCTAssertNil(game.open())
        game.advance(288)
        let earlier = game.report.served
        game.advance(12)
        XCTAssertGreaterThan(game.report.served, earlier)
        XCTAssertGreaterThanOrEqual(game.report.served, 40)
        XCTAssertEqual(game.report.missed, 0)
        XCTAssertEqual(game.report.supplies, 0)
    }

    func testForecastFindsSharedShortagesAndAccountsForEachSale() throws {
        var game = GameState()
        game.stock.removeAll { $0.ingredient == "milk" }
        let plan = game.forecast()
        XCTAssertEqual(plan.report.served, 20)
        XCTAssertEqual(plan.report.service?.short, 26)
        XCTAssertEqual(plan.basket, ["milk": 26])
        XCTAssertEqual(plan.cost, 52)
        XCTAssertEqual(game.quantity("milk"), 0)
        XCTAssertNil(game.fillPantry())
        XCTAssertEqual(game.coins, 848)
        XCTAssertEqual(game.report.supplies, 52)
        XCTAssertNotNil(game.fillPantry())
        let ready = game.forecast()
        XCTAssertNil(game.open())
        game.advance(300)
        XCTAssertEqual(game.report.revenue, ready.report.revenue)
        XCTAssertEqual(game.report.served, ready.report.served)
        let service = try XCTUnwrap(game.report.service)
        XCTAssertEqual(service, ready.report.service)
        XCTAssertEqual(service.bestsellers.first?.sold, 20)
        // Seven coins of ingredients per latte, plus tips from recipe practice.
        XCTAssertEqual(service.bestsellers.first?.margin, 140 + 5)
        XCTAssertEqual(service.bestsellers.reduce(0) { $0 + $1.revenue }, game.report.revenue)
        XCTAssertEqual(service.periods.values.reduce(0) { $0 + $1.served }, 46)
    }

    func testUpgradesAndTrainingHelpShortShiftsWithoutSkippingPay() throws {
        var game = GameState()
        game.staff[1].resting = true
        game.menu = [game.menu[0]]
        game.stock = ["milk", "beans"].map { .init(ingredient: $0, quantity: 60, expires: 3, quality: 1) }
        let basic = game.forecast().report
        XCTAssertGreaterThan(basic.service?.busy ?? 0, 0)
        XCTAssertNotNil(game.specialise("ollie", in: .drinks))
        XCTAssertNil(game.train("ollie"))
        XCTAssertNil(game.specialise("ollie", in: .drinks))
        XCTAssertNotNil(game.specialise("ollie", in: .drinks))
        var trained = game
        XCTAssertNil(trained.train("ollie"))
        XCTAssertNil(trained.specialise("ollie", in: .drinks))
        XCTAssertNil(trained.open())
        trained.advance(300)
        XCTAssertEqual(trained.report.served, 46)
        XCTAssertEqual(trained.report.wages, 32)
        XCTAssertGreaterThan(trained.reputation, 48)
        XCTAssertNil(game.upgrade(.oven))
        XCTAssertEqual(game.forecast().report.served, basic.served)
        XCTAssertNil(game.upgrade(.espresso))
        XCTAssertNotNil(game.upgrade(.espresso))
        XCTAssertEqual(game.forecast().report.served, 46)
        XCTAssertNil(game.upgrade(.fridge))
        XCTAssertEqual(game.capacity, 200)
        XCTAssertEqual(game.coins, 900 - game.report.investments)
        XCTAssertNil(game.order("milk", quantity: 1, artisan: false))
        XCTAssertEqual(game.stock.last?.expires, 4)
        XCTAssertEqual(game.stock.first?.expires, 3)
        XCTAssertNil(game.open())
        XCTAssertNotNil(game.specialise("ollie", in: .care))
        XCTAssertNotNil(game.upgrade(.oven))
    }

    func testLocalNoticesAndWeeklyCashFlowAcrossThreeSites() throws {
        var world = Neighborhood()
        world.coins = 5000
        let start = world.coins
        world.locations[0].state.reputation = 80
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.expand("garden"))
        for cafe in world.locations {
            XCTAssertNil(world.visit(cafe.id))
            let id = world.activeGame.staff[0].id
            XCTAssertNil(world.activeGame.train(id))
            XCTAssertNil(world.promote(id))
            XCTAssertNil(world.activeGame.upgrade(.fridge))
        }
        var log = ["day,site,forecast,served,missed,short,busy,revenue,supplies,pay,upkeep,investments,notice,grant,rewards,net"]
        for day in 1...7 {
            var expected: [String: DayReport] = [:]
            for cafe in world.locations {
                XCTAssertNil(world.visit(cafe.id))
                if day == 1 {
                    let before = world.activeGame.forecast().report
                    XCTAssertNil(world.activeGame.postNotice(.lunch))
                    XCTAssertNotNil(world.activeGame.postNotice(.breakfast))
                    let after = world.activeGame.forecast().report
                    XCTAssertEqual(after.served + after.missed, before.served + before.missed + 6)
                    XCTAssertEqual(after.publicity, 24)
                } else {
                    XCTAssertNil(world.activeGame.report.notice)
                }
                world.prepareManager(at: world.activeIndex)
                if world.activeGame.forecast().cost > 0 { XCTAssertNil(world.activeGame.fillPantry()) }
                expected[cafe.id] = world.activeGame.forecast().report
            }
            XCTAssertNil(world.openDay())
            world.advance(300)
            for cafe in world.locations {
                let actual = cafe.state.report
                XCTAssertEqual(actual.service, expected[cafe.id]?.service)
                XCTAssertEqual(actual.profit, expected[cafe.id]?.profit)
                XCTAssertEqual(actual.service?.short, 0)
                XCTAssertGreaterThan(actual.profit, day == 1 ? -2500 : 0)
                XCTAssertEqual(actual.wages, cafe.state.payroll)
                let figures = [expected[cafe.id]?.served ?? 0, actual.served, actual.missed,
                               actual.service?.short ?? 0, actual.service?.busy ?? 0, actual.revenue,
                               actual.supplies, actual.wages, actual.upkeep, actual.investments,
                               actual.publicity, actual.grant, actual.reward ?? 0, actual.net]
                log.append("\(day),\(cafe.id)," + figures.map(String.init).joined(separator: ","))
            }
            let crowds = world.locations.map { $0.state.report.service?.crowds }
            XCTAssertNotEqual(crowds[0], crowds[1])
            XCTAssertNotEqual(crowds[0], crowds[2])
            if day < 7 { world.nextDay() }
        }
        let attachment = XCTAttachment(string: log.joined(separator: "\n"))
        attachment.name = "three-site-accounts"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertEqual(world.locations[0].state.weeks.first?.days.count, 7)
        XCTAssertEqual(world.locations.reduce(start) { $0 + ($1.state.weeks.first?.net ?? 0) }, world.coins)
        world.nextDay()
        XCTAssertEqual(world.locations.reduce(start) { $0 + ($1.state.weeks.first?.net ?? 0) }, world.coins)
    }

    /// Mirrors ManagerForecastJourneyTests: the forecast order counts regulars and
    /// pairings, fills every gap once, and a second checklist run buys nothing more.
    func testManagerForecastOrderMatchesTheJourneyPurse() throws {
        var world = Neighborhood()
        XCTAssertNil(world.activeGame.postNotice(.lunch))
        XCTAssertNil(world.activeGame.train("ollie"))
        world.coins = world.activeGame.coins
        XCTAssertNil(world.promote("ollie"))
        world.locations[world.activeIndex].policy.useForecast = true
        XCTAssertEqual(world.coins, 771)
        world.prepareManager(at: world.activeIndex)
        XCTAssertEqual(world.coins, 753)
        world.prepareManager(at: world.activeIndex)
        XCTAssertEqual(world.coins, 753)
        let plan = world.activeGame.forecast(booking: world.locations[world.activeIndex].booking)
        XCTAssertEqual(plan.report.service?.short, 0)
        XCTAssertEqual(plan.report.served, 52)
    }

    func testCapacityPriceAndBatchCostsAreSeparateFromStockAndCash() throws {
        var game = GameState()
        game.menu = [.init(id: "tea", name: "Peachy", price: 9)]
        game.stock = [.init(ingredient: "tea", quantity: 50, expires: 8, quality: 1),
                      .init(ingredient: "tea", quantity: 3, expires: 2, quality: 2)]
        game.furniture = []
        let scarce = game.forecast().report
        XCTAssertEqual(scarce.service?.full, 9)
        // Margin counts practice tips as tea revenue, matching the guest book total.
        XCTAssertEqual(scarce.service?.items["tea"]?.margin, 37 * 7 - 3 + (scarce.tips ?? 0))
        XCTAssertEqual(scarce.supplies, 0)
        game.menu[0].price = 20
        let plan = game.forecast()
        XCTAssertNil(game.open())
        game.advance(300)
        let ledger = try XCTUnwrap(game.report.service)
        XCTAssertEqual(ledger, plan.report.service)
        XCTAssertGreaterThan(ledger.pricedOut, 0)
        XCTAssertEqual(ledger.short, 0)
        XCTAssertEqual(ledger.full + ledger.pricedOut + ledger.busy, game.report.missed)
        XCTAssertEqual(ledger.items["tea"]?.name, "Peachy")
        XCTAssertEqual(game.coins, 900 + game.report.net)
    }

    func testSuggestedOrderReservesIncomingSpaceAndCannotPartBuyARecipe() {
        var game = GameState()
        game.menu = [game.menu[0]]
        game.stock = []
        game.coins = 4
        XCTAssertTrue(game.forecast().limited)
        XCTAssertNotNil(game.fillPantry())
        XCTAssertEqual(game.coins, 4)
        game.coins = 900
        XCTAssertNil(game.order("milk", quantity: 137, artisan: true))
        XCTAssertEqual(game.forecast().basket, ["beans": 1, "milk": 1])
        XCTAssertNil(game.fillPantry())
        XCTAssertEqual(game.stored, 2)
        XCTAssertNotNil(game.fillPantry())
        XCTAssertEqual(game.report.supplies, 416)
        XCTAssertNil(game.open())
        XCTAssertNotNil(game.fillPantry())
        XCTAssertNotNil(game.postNotice(.lunch))
        game.advance(300)
        XCTAssertEqual(game.report.served, 1)
    }

    func testClosedShopRefundsNoticeAndRestoresCare() {
        var world = Neighborhood()
        world.activeGame.reputation = 80
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.visit("bookshop"))
        XCTAssertNil(world.activeGame.postNotice(.breakfast))
        XCTAssertNil(world.visit("home"))
        XCTAssertNil(world.openDay())
        world.advance(300)
        let cafe = world.locations[1].state
        XCTAssertNil(cafe.report.notice)
        XCTAssertEqual(cafe.report.wages, cafe.payroll)
        XCTAssertTrue(cafe.staff.allSatisfy { $0.energy == 100 })
        XCTAssertEqual(world.coins, 900 + world.locations.reduce(0) { $0 + $1.state.report.net })
    }

    func testUnassistedAndPlannedSecondWeek() {
        var planned = GameState()
        for day in 1...14 {
            if day > 1 {
                planned.staff[0].resting = day.isMultiple(of: 4)
                planned.staff[1].resting = day % 4 == 3
                if planned.forecast().cost > 0 { XCTAssertNil(planned.fillPantry()) }
            }
            let prediction = planned.forecast().report
            XCTAssertNil(planned.open())
            planned.advance(300)
            XCTAssertEqual(planned.report.service, prediction.service)
            XCTAssertGreaterThan(planned.report.profit, 0)
            XCTAssertEqual(planned.report.grant, 0)
            XCTAssertLessThanOrEqual(planned.stored, planned.capacity)
            if day == 1 {
                var unaided = planned
                unaided.nextDay()
                XCTAssertNil(unaided.open())
                unaided.advance(300)
                XCTAssertLessThan(unaided.report.served, 5)
            }
            planned.nextDay()
        }
        XCTAssertEqual(planned.weeks.map(\.id), [2, 1])
        XCTAssertEqual(planned.weeks.reduce(900) { $0 + $1.net }, planned.coins)
    }

    func testManagerCanFollowTheForecastWithinBudgetAndKeepArtisanOrders() {
        var world = Neighborhood()
        XCTAssertNil(world.activeGame.train("ollie"))
        XCTAssertNil(world.promote("ollie"))
        XCTAssertNil(world.openDay())
        world.advance(300)
        world.nextDay()
        world.locations[0].policy.useForecast = true
        world.locations[0].policy.dailyBudget = 120
        XCTAssertNil(world.activeGame.order("tea", quantity: 4, artisan: true))
        let start = world.coins
        world.prepareManager(at: 0)
        XCTAssertLessThanOrEqual(start - world.coins, 120)
        XCTAssertGreaterThan(world.activeGame.quantity("tea"), 12)
        XCTAssertEqual(world.activeGame.pending, 4)
        XCTAssertEqual(world.locations[0].managerReport?.spent, start - world.coins)
        world.locations[0].policy.dailyBudget = 400
        world.prepareManager(at: 0)
        let end = world.coins
        XCTAssertEqual(world.activeGame.forecast().report.service?.short, 0)
        XCTAssertLessThanOrEqual(world.activeGame.stored + world.activeGame.pending, 140)
        XCTAssertEqual(world.locations[0].managerReport?.spent, start - end)
        XCTAssertNil(world.openDay())
        XCTAssertEqual(world.coins, end)
        world.advance(300)
        XCTAssertEqual(world.activeGame.report.service?.short, 0)
        world.nextDay()
        XCTAssertEqual(world.activeGame.quantity("tea"), 4)
    }

    func testReaderOrdersAreCountedInBothTheForecastAndGuestMix() throws {
        var game = GameState()
        game.furniture.append(.init(furnitureID: "armchair", column: 7, row: 2))
        XCTAssertNil(game.fillPantry())
        let predicted = game.forecast().report
        XCTAssertNil(game.open())
        game.advance(300)
        let ledger = try XCTUnwrap(game.report.service)
        XCTAssertEqual(ledger, predicted.service)
        XCTAssertEqual(ledger.crowds.values.reduce(0, +), 48)
        XCTAssertEqual(ledger.crowds["Reader orders"], 2)
        XCTAssertEqual(ledger.short, 0)
    }
}

@MainActor final class PlanningSaveTests: XCTestCase {
    func testLegacyAndNewReportsKeepCustomisationsAndResumeExactly() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        var legacy = GameState()
        legacy.menu[0].name = "My favourite"
        legacy.staff[0].skill = 3
        legacy.staff[0].accessory = "Bow"
        legacy.history = [DayReport(day: 1, revenue: 71)]
        legacy.day = 2
        legacy.report = DayReport(day: 2)
        try JSONEncoder().encode(legacy).write(to: url)
        let store = GameStore(saveURL: url)
        XCTAssertNil(store.saveWarning)
        XCTAssertEqual(store.game.staff[0].lessonPoints, 2)
        XCTAssertNil(store.game.specialise("ollie", in: .care))
        XCTAssertNil(store.game.specialise("ollie", in: .care))
        XCTAssertNil(store.game.upgrade(.oven))
        XCTAssertNil(store.game.postNotice(.afternoon))
        let forecast = store.game.forecast().report
        store.open()
        store.neighborhood.advance(128)
        store.save()
        let loaded = GameStore(saveURL: url)
        XCTAssertTrue(loaded.paused)
        XCTAssertEqual(loaded.game.menu[0].name, "My favourite")
        XCTAssertEqual(loaded.game.staff[0].accessory, "Bow")
        XCTAssertEqual(loaded.game.staff[0].rank(.care), 2)
        XCTAssertEqual(loaded.game.equipment, [.oven])
        XCTAssertEqual(loaded.game.report.notice, .afternoon)
        XCTAssertEqual(loaded.game.weeks.first?.net, 71)
        loaded.neighborhood.advance(172)
        XCTAssertEqual(loaded.game.staff[1].energy, 75)
        XCTAssertEqual(loaded.game.report.service, forecast.service)
        XCTAssertEqual(loaded.game.report.net, forecast.net)
    }
}
