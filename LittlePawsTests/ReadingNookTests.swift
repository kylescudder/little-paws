import XCTest
@testable import AppUnderTest

final class ReadingNookTests: XCTestCase {
    /// Default café: one lamp at column 8, row 2.
    private func cafe(chairs: [(String, Int, Int)]) -> GameState {
        var game = GameState()
        game.furniture += chairs.map { PlacedFurniture(furnitureID: $0.0, column: $0.1, row: $0.2) }
        return game
    }
    func testOnlyComfyChairsTouchingALampBecomeNooks() {
        let game = cafe(chairs: [("armchair", 7, 2), ("wicker-chair", 9, 3), ("mushroom-chair", 0, 3), ("wood-chair", 7, 3), ("stool", 9, 2)])
        XCTAssertEqual(Set(game.readingNooks.map { "\($0.column),\($0.row)" }), ["7,2", "9,3"])
        XCTAssertEqual(Furniture.all.filter(\.isComfy).map(\.id), ["armchair", "wicker-chair", "mushroom-chair"])
    }
    func testNookNeedsALampRatherThanTheChairAlone() {
        var game = cafe(chairs: [("armchair", 6, 2)])
        XCTAssertTrue(game.readingNooks.isEmpty)
        game.furniture.removeAll { Furniture.find($0.furnitureID).category == .lamps }
        game.furniture.append(.init(furnitureID: "floor-lamp", column: 5, row: 3))
        XCTAssertEqual(game.readingNooks.count, 1)
    }
    func testAtMostThreeReadersSettleInADeterministicOrder() {
        let game = cafe(chairs: [("armchair", 7, 3), ("wicker-chair", 9, 2), ("mushroom-chair", 9, 3), ("armchair", 7, 2)])
        XCTAssertEqual(game.readingNooks.map { "\($0.column),\($0.row)" }, ["7,2", "9,2", "7,3"])
    }
    func testReadersBuyAWarmDrinkAndARefillFromStock() {
        var plain = GameState()
        plain.stock = Ingredient.all.map { StockBatch(ingredient: $0.id, quantity: 80, expires: 9, quality: 1) }
        var lamplit = cafe(chairs: [("armchair", 7, 2), ("wicker-chair", 9, 3)])
        lamplit.stock = plain.stock
        XCTAssertNil(plain.open()); XCTAssertNil(lamplit.open())
        plain.advance(300); lamplit.advance(300)
        XCTAssertEqual(lamplit.report.served, plain.report.served + 4, "Two readers each order once on arrival and once more")
        XCTAssertGreaterThan(lamplit.report.revenue, plain.report.revenue)
        XCTAssertLessThan(lamplit.stored, plain.stored)
        XCTAssertGreaterThan(lamplit.reputation, plain.reputation)
        XCTAssertEqual(lamplit.report.missed, plain.report.missed)
        XCTAssertTrue(lamplit.journal.contains("2 readers lost the afternoon to good books by lamplight."))
    }
    func testReadersWithoutAWarmDrinkStillReadAndNeverCountAsMissed() {
        // Warm drinks are off the menu today: readers keep their seats and simply read.
        var plain = GameState()
        for index in plain.menu.indices where plain.menu[index].id != "bun" { plain.menu[index].enabled = false }
        var lamplit = cafe(chairs: [("armchair", 7, 2)])
        lamplit.menu = plain.menu
        XCTAssertNil(plain.open()); XCTAssertNil(lamplit.open())
        lamplit.advance(GameState.readerArrival(0))
        XCTAssertTrue(lamplit.readerIsSeated(0))
        plain.advance(300); lamplit.advance(300)
        XCTAssertEqual(lamplit.report.missed, plain.report.missed)
        XCTAssertEqual(lamplit.report.served, plain.report.served)
        XCTAssertEqual(lamplit.report.revenue, plain.report.revenue)
    }
    func testReadersArriveDuringServiceAndLingerForTheReview() {
        var game = cafe(chairs: [("armchair", 7, 2)])
        XCTAssertFalse(game.readerIsSeated(0))
        XCTAssertNil(game.open())
        game.advance(GameState.readerArrival(0) - 1)
        XCTAssertFalse(game.readerIsSeated(0))
        game.advance(1)
        XCTAssertTrue(game.readerIsSeated(0))
        game.advance(300)
        XCTAssertEqual(game.phase, .review)
        XCTAssertTrue(game.readerIsSeated(0))
    }
    func testLightingIsDeepEnoughForLampsToRead() {
        XCTAssertGreaterThanOrEqual(CafeLighting.shade(weather: .clear, evening: 0), 0.4)
        XCTAssertGreaterThan(CafeLighting.shade(weather: .rain, evening: 0), CafeLighting.shade(weather: .clear, evening: 0))
        XCTAssertGreaterThan(CafeLighting.shade(weather: .clear, evening: 0.5), CafeLighting.shade(weather: .clear, evening: 0))
        XCTAssertLessThanOrEqual(CafeLighting.shade(weather: .rain, evening: 0.6), 0.76, "Unlit corners stay dim, never black")
        XCTAssertGreaterThan(CafeLighting.daylight(weather: .clear, evening: 0), CafeLighting.daylight(weather: .rain, evening: 0))
        XCTAssertLessThan(CafeLighting.daylight(weather: .clear, evening: 0.6), CafeLighting.daylight(weather: .clear, evening: 0))
    }
}
