import XCTest
@testable import AppUnderTest

final class CafeExpansionTests: XCTestCase {
    private func rich() -> GameState {
        var game = GameState()
        game.coins = 100_000
        return game
    }
    func testEachSquareCostsOneMoreShareWhereverItGoes() {
        XCTAssertEqual((1...5).map { CafeRoom.cost(number: $0) }, [500, 1000, 1500, 2000, 2500])
        var game = rich()
        XCTAssertEqual(game.plots, CafeRoom.original)
        XCTAssertEqual(game.nextExpansionCost, 500)
        XCTAssertNil(game.expand(RoomPlot(x: 5, y: 0)))
        XCTAssertEqual(game.coins, 99_500)
        XCTAssertEqual(game.report.investments, 500)
        XCTAssertNil(game.expand(RoomPlot(x: -1, y: 2)))
        XCTAssertEqual(game.coins, 98_500, "The second square costs twice the first, anywhere")
        XCTAssertNil(game.expand(RoomPlot(x: 2, y: -1)))
        XCTAssertNil(game.expand(RoomPlot(x: 1, y: 3)))
        XCTAssertEqual(game.coins, 95_000, "500 + 1000 + 1500 + 2000")
        XCTAssertEqual(game.expansionCount, 4)
        XCTAssertEqual(game.nextExpansionCost, 2500)
        XCTAssertTrue(game.contains(column: 11, row: 1))
        XCTAssertTrue(game.contains(column: -2, row: 5))
        XCTAssertTrue(game.contains(column: 5, row: -2))
        XCTAssertFalse(game.contains(column: 10, row: 2))
    }
    func testOnlySquaresTouchingTheCafeWithinTheStreetCanBeBought() {
        var game = rich()
        XCTAssertEqual(game.expand(RoomPlot(x: 6, y: 0)), "Choose a square that touches the café.")
        XCTAssertEqual(game.expand(RoomPlot(x: 4, y: 3)), "Keep the path to the front door clear.")
        XCTAssertEqual(game.expand(RoomPlot(x: 0, y: -1)), "The kitchen needs its back wall.")
        XCTAssertEqual(game.expand(RoomPlot(x: 2, y: 1)), "That square is already part of the café.")
        XCTAssertNil(game.expand(RoomPlot(x: 5, y: 0)))
        XCTAssertNil(game.expand(RoomPlot(x: 6, y: 0)))
        XCTAssertEqual(game.expand(RoomPlot(x: 7, y: 0)), "The street ends there.")
        XCTAssertEqual(game.coins, 98_500, "Refused squares cost nothing")
        XCTAssertFalse(game.buyablePlots.contains(RoomPlot(x: 7, y: 0)))
        XCTAssertTrue(game.buyablePlots.contains(RoomPlot(x: 6, y: 1)))
        // Buy every square the street allows; then there is nothing left to offer.
        game.coins = 10_000_000
        for _ in 0..<CafeRoom.lot.count {
            guard let plot = game.buyablePlots.first else { break }
            XCTAssertNil(game.expand(plot))
        }
        XCTAssertEqual(game.plots.count, CafeRoom.lot.count - CafeRoom.reserved.count)
        XCTAssertNil(game.nextExpansionCost)
    }
    func testSquaresNeedTheFullPriceAndAQuietCafe() {
        var game = GameState()
        game.coins = 499
        XCTAssertEqual(game.expand(RoomPlot(x: 5, y: 0)), "Save \(500.formatted()) coins to expand the café.")
        XCTAssertEqual(game.coins, 499)
        game.coins = 5000
        game.phase = .service
        XCTAssertNotNil(game.expand(RoomPlot(x: 5, y: 0)))
        XCTAssertEqual(game.expansionCount, 0)
        XCTAssertEqual(game.coins, 5000)
    }
    func testNewSquaresTakeFurnitureWithWallsAndAislesInTheRightPlaces() {
        var game = rich()
        game.owned = ["wood-table": 4, "framed-print": 2]
        XCTAssertEqual(game.place("wood-table", column: 10, row: 3), "Choose a spot inside the café.")
        XCTAssertNil(game.expand(RoomPlot(x: 5, y: 1)))
        XCTAssertNil(game.place("wood-table", column: 10, row: 3))
        XCTAssertEqual(game.place("wood-table", column: 11, row: 2), "Choose a spot on the café floor.", "An alcove's top row carries its own back wall")
        XCTAssertNil(game.place("framed-print", column: 11, row: 2))
        // Growing back turns the old wall row into floor and gives the new square the wall.
        XCTAssertNil(game.expand(RoomPlot(x: 2, y: -1)))
        XCTAssertTrue(game.isWallTile(column: 4, row: -2))
        XCTAssertFalse(game.isWallTile(column: 4, row: 0))
        XCTAssertNil(game.place("wood-table", column: 4, row: 0))
        XCTAssertNil(game.place("wood-table", column: 5, row: -1))
        XCTAssertNil(game.place("framed-print", column: 5, row: -2))
        // The aisles run the whole length of the café, in new squares too.
        XCTAssertNil(game.expand(RoomPlot(x: 5, y: 2)))
        XCTAssertEqual(game.place("wood-table", column: 10, row: 5), "Keep this walkway clear for your cats.")
    }
    func testWallPiecesFollowTheirWallBackAndOrdinaryFurnitureStays() {
        var game = rich()
        let floorPieces = game.furniture.filter { $0.row > 0 }.map { [$0.column, $0.row] }
        XCTAssertTrue(game.furniture.contains { $0.furnitureID == "menu-board" && $0.column == 3 && $0.row == 0 })
        XCTAssertNil(game.expand(RoomPlot(x: 1, y: -1)))
        XCTAssertTrue(game.furniture.contains { $0.furnitureID == "menu-board" && $0.column == 3 && $0.row == -2 })
        XCTAssertTrue(game.furniture.contains { $0.furnitureID == "framed-print" && $0.column == 0 && $0.row == 0 })
        XCTAssertEqual(game.furniture.filter { $0.row > 0 }.map { [$0.column, $0.row] }, floorPieces)
        XCTAssertEqual(game.place("menu-board", column: 3, row: 0), "Choose a piece from your collection first.")
    }
    func testFillingACourtyardStoresAWallPieceWhoseNewSpotIsTaken() {
        var game = rich()
        // A courtyard: squares behind column pair 3, then one more row back over a gap.
        XCTAssertNil(game.expand(RoomPlot(x: 3, y: -1)))
        XCTAssertNil(game.expand(RoomPlot(x: 3, y: -2)))
        XCTAssertNil(game.expand(RoomPlot(x: 2, y: -2)))
        XCTAssertTrue(game.isWallTile(column: 4, row: -4))
        XCTAssertTrue(game.isWallTile(column: 4, row: 0), "The original wall still faces the courtyard")
        game.owned = ["framed-print": 2]
        XCTAssertNil(game.place("framed-print", column: 4, row: 0))
        XCTAssertNil(game.place("framed-print", column: 4, row: -4))
        XCTAssertNil(game.expand(RoomPlot(x: 2, y: -1)))
        XCTAssertEqual(game.furniture.filter { $0.column == 4 }.map(\.row), [-4])
        XCTAssertEqual(game.owned["framed-print"], 1, "The displaced print goes back into storage")
    }
    func testSquaresSpendTheSharedPurseForTheActiveCafeOnly() {
        var world = Neighborhood()
        world.coins = 4000
        world.locations.append(.init(id: "bookshop", state: GameState()))
        var active = world.activeGame
        XCTAssertNil(active.expand(RoomPlot(x: -1, y: 0)))
        world.activeGame = active
        XCTAssertEqual(world.coins, 3500)
        XCTAssertEqual(world.locations[0].state.expansionCount, 1)
        XCTAssertEqual(world.locations[1].state.expansionCount, 0, "Each café is expanded separately")
    }
    func testSavesKeepBoughtSquaresAndOlderSavesLoadAtTheOriginalSize() throws {
        var game = rich()
        XCTAssertNil(game.expand(RoomPlot(x: -1, y: 1)))
        XCTAssertNil(game.expand(RoomPlot(x: 5, y: 2)))
        let restored = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(restored.extraPlots, [RoomPlot(x: -1, y: 1), RoomPlot(x: 5, y: 2)])
        XCTAssertEqual(restored.nextExpansionCost, 1500)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(GameState())) as? [String: Any])
        json.removeValue(forKey: "extraPlots")
        let old = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old.plots, CafeRoom.original)
        XCTAssertEqual(old.nextExpansionCost, 500)
    }
    func testSquaresUseFloorDivisionForNegativeTiles() {
        XCTAssertEqual(RoomPlot.containing(column: -1, row: -1), RoomPlot(x: -1, y: -1))
        XCTAssertEqual(RoomPlot.containing(column: -3, row: 0), RoomPlot(x: -2, y: 0))
        XCTAssertEqual(RoomPlot.containing(column: 9, row: 5), RoomPlot(x: 4, y: 2))
        XCTAssertEqual(RoomPlot(x: -1, y: -2).columns, -2...(-1))
        XCTAssertEqual(RoomPlot(x: -1, y: -2).rows, -4...(-3))
    }
    func testTheOriginalSceneIsUnchangedAndGrowsWithTheShape() {
        var game = GameState()
        let original = CafeLayout(game)
        XCTAssertEqual(original.bounds, CGRect(x: 0, y: 0, width: 500, height: 310))
        XCTAssertEqual(original.windows, [.init(x: 83, dy: 0), .init(x: 214, dy: 0)])
        XCTAssertEqual(original.sign, .init(x: 319, dy: 0))
        XCTAssertEqual(original.tile(at: CGPoint(x: 52, y: 60)).map { [$0.column, $0.row] }, [0, 0], "Tapping the wall picks the wall tile")
        XCTAssertEqual(original.tile(at: CGPoint(x: 52, y: 200)).map { [$0.column, $0.row] }, [0, 3])
        XCTAssertNil(original.tile(at: CGPoint(x: 480, y: 200)))
        XCTAssertEqual(original.aisleEnd(row: 1), 256)

        game.extraPlots = [RoomPlot(x: -1, y: 0), RoomPlot(x: 5, y: 0), RoomPlot(x: 5, y: 1), RoomPlot(x: 2, y: -1), RoomPlot(x: 1, y: 3)]
        let grown = CafeLayout(game)
        XCTAssertEqual(grown.bounds, CGRect(x: -88, y: -62, width: 500 + 176, height: 310 + 124))
        XCTAssertEqual(grown.aisleEnd(row: 1), 256 + 88)
        XCTAssertEqual(grown.aisleEnd(row: 5), 256)
        XCTAssertNotNil(grown.tile(at: CGPoint(x: 470 + 22, y: 140)))
        XCTAssertNil(grown.tile(at: CGPoint(x: 470 + 22, y: 230)), "The new squares on the right stop at row 3")
        XCTAssertTrue(grown.isWall(4, -2))
        XCTAssertFalse(grown.isWall(4, 0))
        if let sign = grown.sign {
            for window in grown.windows where window.dy == sign.dy { XCTAssertTrue(window.x + 65 < sign.x || window.x > sign.x + 113, "\(window)") }
        }
        for window in grown.windows { XCTAssertTrue(grown.isWall(Int((window.x - 30) / 44), Int((window.dy) / 31)), "\(window) hangs on a back wall") }
    }
}
