import XCTest
@testable import AppUnderTest

/// Outdoor dining: patio tables add a modest, deterministic number of guests during service.
/// Weather only decides where those guests sit; it never changes what the café earns.
final class PatioDiningTests: XCTestCase {
    private func stocked(_ patio: [(String, Int)] = []) -> GameState {
        var game = GameState()
        game.stock = Ingredient.all.map { StockBatch(ingredient: $0.id, quantity: 80, expires: 9, quality: 1) }
        if !patio.isEmpty {
            var outside = CafeExterior()
            outside.patio = patio.map { PlacedFurniture(furnitureID: $0.0, column: $0.1, row: 0) }
            game.exterior = outside
        }
        return game
    }
    private func fullDay(_ game: GameState, weather: WeatherKind = .clear) -> GameState {
        var game = game
        XCTAssertNil(game.open())
        game.advance(GameState.dayLength, weather: weather)
        XCTAssertEqual(game.phase, .review)
        return game
    }

    func testAnEmptyPatioOrOneWithoutTablesChangesNothing() {
        let plain = fullDay(stocked())
        var emptyPatio = stocked()
        emptyPatio.exterior = CafeExterior()
        let decorated = stocked([("wood-chair", 0), ("plant-large", 2), ("floor-lamp", 5)])
        XCTAssertTrue(decorated.patioTables.isEmpty, "Chairs, plants and lamps only decorate the patio")
        for other in [fullDay(emptyPatio), fullDay(decorated)] {
            XCTAssertEqual(other.report.served, plain.report.served)
            XCTAssertEqual(other.report.revenue, plain.report.revenue)
            XCTAssertEqual(other.report.missed, plain.report.missed)
            XCTAssertEqual(other.stored, plain.stored)
            XCTAssertNil(other.report.patioGuests)
            XCTAssertNil(other.report.shelteredGuests)
        }
    }

    func testEachPatioTableSeatsAPairWhoOrderOnArrivalAndOnceMore() {
        let plain = fullDay(stocked())
        let patio = fullDay(stocked([("wood-chair", 0), ("wood-table", 1)]))
        XCTAssertEqual(patio.report.patioGuests, GameState.guestsPerPatioTable * 2)
        XCTAssertEqual(patio.report.served, plain.report.served + 4)
        XCTAssertGreaterThan(patio.report.revenue, plain.report.revenue)
        XCTAssertGreaterThan(patio.reputation, plain.reputation)
        XCTAssertLessThan(patio.stored, plain.stored, "Patio orders come out of the café's own stock")
        XCTAssertEqual(patio.report.missed, plain.report.missed)
        XCTAssertTrue(patio.journal.contains("4 guests took their cups out to the patio and lingered in the fresh air."))
    }

    func testAtMostThreePatioTablesWelcomeGuestsFromTheLowestSpot() {
        let full = stocked([("stone-table", 5), ("wood-table", 0), ("cloth-table", 3), ("wood-table", 1), ("wood-table", 2), ("cloth-table", 4)])
        XCTAssertEqual(full.patioTables.map(\.column), [0, 1, 2])
        let plain = fullDay(stocked())
        let day = fullDay(full)
        XCTAssertEqual(day.report.patioGuests, GameState.maxPatioTables * GameState.guestsPerPatioTable * 2)
        XCTAssertEqual(day.report.served, plain.report.served + 12, "Modest: at most twelve extra visits a day")
    }

    func testPatioSeatsNeverAddIndoorSeats() {
        let plain = stocked()
        let patio = stocked([("wood-table", 0), ("wood-table", 1)])
        XCTAssertEqual(patio.seats, plain.seats)
        XCTAssertEqual(patio.patioSeats, 4)
    }

    func testGuestsArriveAtStaggeredTimesAndLingerForTheReview() {
        var game = stocked([("wood-table", 0), ("wood-table", 3)])
        XCTAssertFalse(game.patioGuestsSeated(0, weather: .clear), "Nobody sits out before opening")
        XCTAssertNil(game.open())
        game.advance(GameState.patioArrival(0) - 1)
        XCTAssertEqual(game.seatedPatioTables(weather: .clear), 0)
        game.advance(1)
        XCTAssertTrue(game.patioGuestsSeated(0, weather: .clear))
        XCTAssertFalse(game.patioGuestsSeated(1, weather: .clear))
        XCTAssertEqual(game.report.patioGuests, 2)
        game.advance(GameState.patioArrival(1) - GameState.patioArrival(0))
        XCTAssertEqual(game.seatedPatioTables(weather: .clear), 2)
        game.advance(GameState.dayLength)
        XCTAssertEqual(game.phase, .review)
        XCTAssertEqual(Set(game.seatedPatioGuests(weather: .clear).values), [0, 1])
        XCTAssertFalse(game.patioGuestsSeated(2, weather: .clear), "Only real tables have guests")
    }

    func testRainOrSnowSendsGuestsInsideWithoutCostingAnything() {
        let patio = stocked([("wood-chair", 0), ("wood-table", 1), ("cloth-table", 4)])
        let clear = fullDay(patio, weather: .clear)
        let plain = fullDay(stocked(), weather: .rain)
        for weather in [WeatherKind.rain, .snow] {
            let wet = fullDay(patio, weather: weather)
            XCTAssertEqual(wet.report.served, clear.report.served, "\(weather)")
            XCTAssertEqual(wet.report.revenue, clear.report.revenue, "\(weather)")
            XCTAssertEqual(wet.reputation, clear.reputation, "\(weather)")
            XCTAssertEqual(wet.stored, clear.stored, "\(weather)")
            XCTAssertEqual(wet.report.missed, clear.report.missed, "\(weather)")
            XCTAssertGreaterThan(wet.report.served, plain.report.served, "A patio is never worse than no patio")
            XCTAssertNil(wet.report.patioGuests)
            XCTAssertEqual(wet.report.shelteredGuests, clear.report.patioGuests)
            XCTAssertEqual(wet.seatedPatioTables(weather: weather), 0, "Guests sit inside, not on a wet patio")
            XCTAssertTrue(wet.journal.contains("The patio stayed quiet today. 8 guests who might have sat outside found a cosy seat indoors instead."))
        }
    }

    func testCloudyAndBreezyDaysStillSitOutside() {
        XCTAssertFalse(GameState.guestsPreferIndoors(.clear))
        XCTAssertFalse(GameState.guestsPreferIndoors(.cloudy))
        XCTAssertFalse(GameState.guestsPreferIndoors(.windy))
        XCTAssertTrue(GameState.guestsPreferIndoors(.rain))
        XCTAssertTrue(GameState.guestsPreferIndoors(.snow))
        let breezy = fullDay(stocked([("wood-table", 0)]), weather: .windy)
        XCTAssertEqual(breezy.report.patioGuests, 4)
        XCTAssertNil(breezy.report.shelteredGuests)
    }

    func testPatioGuestsWithNothingToOrderAreNeverMissed() {
        // Every price is well above fair today: indoor customers sometimes leave, patio guests just enjoy the air.
        var plain = stocked()
        for index in plain.menu.indices { plain.menu[index].price += 10 }
        var patio = stocked([("wood-table", 0), ("wood-table", 1)])
        patio.menu = plain.menu
        let plainDay = fullDay(plain), patioDay = fullDay(patio)
        XCTAssertEqual(patioDay.report.missed, plainDay.report.missed)
        XCTAssertEqual(patioDay.report.served, plainDay.report.served)
        XCTAssertNil(patioDay.report.patioGuests)
        XCTAssertFalse(patioDay.journal.contains { $0.contains("patio") })
    }

    func testTheNeighbourhoodPassesTodaysWeatherToEveryCafe() {
        var world = Neighborhood()
        world.weather = CafeWeather(kind: .snow, daysRemaining: 2)
        var outside = CafeExterior()
        outside.patio = [PlacedFurniture(furnitureID: "wood-table", column: 0, row: 0)]
        world.locations[0].state.exterior = outside
        world.locations[0].state.stock = stocked().stock
        XCTAssertNil(world.openDay())
        world.advance(GameState.dayLength)
        XCTAssertEqual(world.phase, .review)
        XCTAssertNil(world.activeGame.report.patioGuests)
        XCTAssertEqual(world.activeGame.report.shelteredGuests, 4)
    }

    func testReportsFromOlderSavesDecodeWithoutPatioCounts() throws {
        let old = #"{"day":3,"revenue":40,"served":9,"missed":1,"wages":20,"upkeep":16,"supplies":0,"waste":0,"investments":0,"grant":0}"#
        let report = try JSONDecoder().decode(DayReport.self, from: Data(old.utf8))
        XCTAssertNil(report.patioGuests)
        XCTAssertNil(report.shelteredGuests)
        XCTAssertEqual(report.served, 9)
        let day = fullDay(stocked([("wood-table", 0)]))
        let restored = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(day))
        XCTAssertEqual(restored.report.patioGuests, 4)
        XCTAssertEqual(restored.seatedPatioTables(weather: .clear), 1, "Guests linger after a relaunch during the review")
    }
}
