import XCTest
@testable import AppUnderTest

final class FurnitureActivityTests: XCTestCase {
    func testBookClubUsesTwoFreeChairsAndLeavesNookToItsReader() throws {
        var game = GameState()
        for (id, column, row) in [("bookshelf",6,3), ("wood-chair",5,3), ("armchair",7,3)] {
            XCTAssertNil(game.buy(id))
            XCTAssertNil(game.place(id, column: column, row: row))
        }
        XCTAssertTrue(game.activities(weather: .clear).isEmpty)
        XCTAssertNil(game.buy("stool"))
        XCTAssertNil(game.place("stool", column: 6, row: 4))
        let club = try XCTUnwrap(game.activities(weather: .clear).first)
        XCTAssertEqual(club.kind, .bookClub)
        XCTAssertEqual(club.places.map(\.column), [5,6])
        game.storeFurniture(club.places[0].id)
        XCTAssertTrue(game.activities(weather: .clear).isEmpty)
        XCTAssertEqual(game.readingNooks.count, 1)
    }
    func testAnAfternoonAtTheCafeHasUniquePlacesAndRealRestingStaff() throws {
        var game = GameState()
        game.furniture = []
        game.staff[1].resting = true
        for (id, c, r) in [("game-table",1,2), ("wood-chair",0,2), ("stool",2,2),
                           ("fireplace",3,2), ("armchair",4,2), ("stool",3,3),
                           ("piano",5,2), ("record-player",6,2), ("pastry-case",7,2),
                           ("cat-bed",8,2), ("cat-bed",9,4), ("noticeboard",6,0)] {
            game.owned[id] = 1
            XCTAssertNil(game.place(id, column: c, row: r))
        }
        let groups = game.activities(weather: .clear)
        XCTAssertEqual(Set(groups.map(\.kind)), [.games, .fire, .piano, .records, .pastry, .nap, .request])
        let places = groups.flatMap(\.places).map(\.id)
        XCTAssertEqual(Set(places).count, 9)
        XCTAssertEqual(places.count, 9)
        XCTAssertEqual(groups.compactMap(\.sleeper).map(\.name), ["Freddie"])
        XCTAssertNil(game.open())
        XCTAssertFalse(groups.contains { $0.isActive(in: game, operating: true) })
        game.advance(92)
        XCTAssertTrue(groups.allSatisfy { $0.isActive(in: game, operating: true) })
        XCTAssertFalse(groups.contains { $0.isActive(in: game, operating: false) })
        game.advance(208)
        XCTAssertEqual(game.staff[1].energy, 100)
        XCTAssertEqual(game.report.wages, game.payroll)
    }
    func testDiningUsesTheGardenThroughTheDoorAndKeepsActivitySeatsFree() throws {
        var game = GameState()
        game.furniture = []
        game.owned = ["garden-table": 1, "wood-chair": 2, "bookshelf": 1]
        XCTAssertNotNil(game.place("garden-table", column: 3, row: 3))
        XCTAssertNotNil(game.place("garden-table", column: 7, row: 7))
        XCTAssertNotNil(game.place("bookshelf", column: 6, row: 7))
        XCTAssertNil(game.place("garden-table", column: 6, row: 7))
        XCTAssertNil(game.place("bookshelf", column: 2, row: 2))
        for c in [1,3] { XCTAssertNil(game.place("wood-chair", column: c, row: 2)) }
        XCTAssertNil(game.expand(.init(x: 2, y: 3)))
        XCTAssertNil(game.open())
        game.advance(8)
        let layout = CafeLayout(game)
        let visit = try XCTUnwrap(ServicePlan(game, layout: layout, operating: true, weather: .clear).visits.first)
        XCTAssertEqual(visit.table, .init(column: 6, row: 7))
        XCTAssertGreaterThan(visit.seat.y, 310)
        XCTAssertGreaterThan(visit.seat.x - 11, CafeLayout.x(6) + 10, "The diner clears the expanded side wall")
        XCTAssertEqual(layout.tile(at: CGPoint(x: visit.seat.x + 16, y: visit.seat.y - 32)), visit.table, "The parasol is tappable")
        XCTAssertTrue(visit.delivery.contains { $0.y > 286 })
        XCTAssertEqual(layout.tile(at: layout.anchor(column: 6, row: 7)), visit.table)
        XCTAssertEqual(game.report.served, 1)
    }
    func testWindowNeedsRealGlassAndRainAndReturnsToStorageAfterBuilding() throws {
        var game = GameState()
        XCTAssertNil(game.buy("window-counter"))
        XCTAssertNotNil(game.place("window-counter", column: 7, row: 0))
        XCTAssertNotNil(game.place("window-counter", column: 5, row: 1))
        XCTAssertNil(game.place("window-counter", column: 5, row: 0))
        XCTAssertTrue(game.activities(weather: .clear).isEmpty)
        XCTAssertEqual(game.activities(weather: .rain).map(\.kind), [.rain])
        XCTAssertNil(game.expand(.init(x: 2, y: -1)))
        XCTAssertEqual(game.owned["window-counter"], 1)
        XCTAssertTrue(game.activities(weather: .rain).isEmpty)
    }

    func testNoPerformanceInsideAnEnclosedPocket() {
        var game = GameState()
        game.furniture = [.init(furnitureID: "piano", column: 1, row: 3)]
        for (c,r) in [(0,3),(2,3),(1,2),(1,4)] {
            game.furniture.append(.init(furnitureID: "plant-large", column: c, row: r))
        }
        XCTAssertTrue(game.activities(weather: .clear).isEmpty)
        game.storeFurniture(game.furniture.last!.id)
        XCTAssertEqual(game.activities(weather: .clear).map(\.kind), [.piano])
    }
    @MainActor func testOptionalOrdersUseTheActualMenuOnceAcrossPausedReload() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let store = GameStore(saveURL: url)
        var game = GameState()
        game.menu[0].name = "House blend"
        for (id,c,r) in [("noticeboard",6,0), ("noticeboard",7,0), ("pastry-case",6,2)] {
            XCTAssertNil(game.buy(id))
            XCTAssertNil(game.place(id, column: c, row: r))
        }
        XCTAssertEqual(game.boardRequest?.name, "House blend")
        var plain = game
        plain.furniture.removeAll { ["noticeboard","pastry-case"].contains($0.furnitureID) }
        XCTAssertNil(plain.open())
        plain.advance(20)
        store.game = game
        store.open()
        store.neighborhood.advance(12)
        store.save()
        let resumed = GameStore(saveURL: url)
        XCTAssertTrue(resumed.paused)
        resumed.tick()
        XCTAssertEqual(resumed.game.tick, 12)
        XCTAssertEqual(resumed.game.report.requestServed, "House blend")
        resumed.toggleServicePause()
        resumed.neighborhood.advance(8)
        XCTAssertEqual(resumed.game.report.served, plain.report.served + 2)
        XCTAssertEqual(resumed.game.report.revenue, plain.report.revenue + 29)
        XCTAssertEqual(resumed.game.stored, plain.stored - 5)
        XCTAssertEqual(resumed.game.serviceBatches, plain.serviceBatches)
        XCTAssertEqual(resumed.game.report.pastrySold, "Pawprint bun")
        game.menu[0].enabled = false
        game.menu[1].enabled = false
        XCTAssertNil(game.open())
        game.advance(20)
        XCTAssertNil(game.report.requestServed)
        XCTAssertNil(game.report.pastrySold)
        XCTAssertEqual(game.report.missed, 0)
    }
    func testPianistFollowsARealPathAndSkipsTheWalkWithReduceMotion() throws {
        var cafe = GameState()
        XCTAssertNil(cafe.buy("piano"))
        XCTAssertNil(cafe.place("piano", column: 4, row: 3))
        let piece = try XCTUnwrap(cafe.furniture.last)
        let balance = cafe.coins
        XCTAssertNil(cafe.restyle(piece.id, look: .init(style: "roses", palette: "cherry")))
        XCTAssertEqual(cafe.coins, balance)
        XCTAssertNil(cafe.open())
        cafe.advance(45)
        let restored = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(cafe))
        XCTAssertEqual(restored.furniture.last?.look, .init(style: "roses", palette: "cherry"))
        let layout = CafeLayout(restored)
        let plan = ServicePlan(restored, layout: layout, operating: true, weather: .clear)
        let point = try XCTUnwrap(plan.frame(at: 45, reduced: false).activityWalks[piece.id])
        let tile = try XCTUnwrap(layout.tile(at: point))
        XCTAssertFalse(cafe.furniture.contains { $0.column == tile.column && $0.row == tile.row })
        XCTAssertFalse(layout.isWall(tile.column, tile.row))
        XCTAssertNotEqual(point, layout.anchor(column: 4, row: 3))
        XCTAssertTrue(plan.frame(at: 45, reduced: true).activityWalks.isEmpty)
        XCTAssertTrue(plan.frame(at: 48, reduced: false).activityWalks.isEmpty)
    }
}
