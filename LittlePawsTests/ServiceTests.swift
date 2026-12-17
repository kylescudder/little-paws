import XCTest
@testable import AppUnderTest

final class ServiceTests: XCTestCase {
    func testOnlyTheGuestWhoGotTheLastTeaReceivesADrink() throws {
        var game = GameState()
        game.stock = [.init(ingredient: "tea", quantity: 1, expires: 2, quality: 1)]
        XCTAssertNil(game.open())
        game.advance(8)
        let batch = try XCTUnwrap(game.serviceBatches?.last)
        XCTAssertEqual(batch.recipeID, "tea")
        XCTAssertEqual(batch.tick, 8)
        XCTAssertEqual(batch.served, 1)
        XCTAssertEqual(batch.missed, 1)
        XCTAssertEqual(game.report.served, 1)
        XCTAssertEqual(game.report.missed, 1)
        XCTAssertEqual(game.coins, 909)
        XCTAssertEqual(game.reputation, 1)
        XCTAssertEqual(game.stored, 0)
    }

    func testRainyPairUsesReachableWindowSeatsAndLeavesNooksFree() throws {
        var game = GameState()
        game.furniture.append(.init(furnitureID: "armchair", column: 7, row: 2))
        XCTAssertNil(game.open())
        game.advance(8)
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .rain)
        XCTAssertEqual(plan.visits.count, 2)
        let first = try XCTUnwrap(plan.visits.first)
        XCTAssertEqual(first.table, .init(column: 2, row: 2))
        XCTAssertEqual(plan.visits.last?.table, first.table)
        XCTAssertNotEqual(plan.visits.last?.seat, first.seat)
        XCTAssertEqual(plan.visits.first?.server, plan.visits.last?.server)
        XCTAssertTrue(ServicePlan(game, layout: CafeLayout(game), operating: false, weather: .rain).visits.isEmpty)
    }

    @MainActor func testFastServiceFreezesBetweenTicksAcrossRelaunch() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let store = GameStore(saveURL: url)
        store.open()
        store.cycleServiceSpeed()
        store.cycleServiceSpeed()
        for _ in 0..<4 { store.tick() }
        XCTAssertEqual(store.game.tick, 16)
        store.toggleServicePause()
        let paused = store.serviceTime(at: .now)
        XCTAssertTrue((12...16).contains(paused))
        store.tick()
        XCTAssertEqual(store.serviceTime(at: Date(timeIntervalSinceNow: 600)), paused)
        let resumed = GameStore(saveURL: url)
        XCTAssertTrue(resumed.paused)
        XCTAssertEqual(resumed.serviceTime(at: .now), paused)
        XCTAssertEqual(resumed.game.serviceBatches, store.game.serviceBatches)
        XCTAssertEqual(resumed.game.report.served, 4)
        resumed.toggleServicePause()
        resumed.tick()
        XCTAssertEqual(resumed.game.tick, 17)
        XCTAssertEqual(resumed.game.report.served, 4)
    }

    func testPairAndTheirServerShareATimelineAndRespectReducedMotion() throws {
        var game = GameState()
        XCTAssertNil(game.open())
        game.advance(22)
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .clear)
        func frame(_ time: Double, reduced: Bool = false) -> ServiceFrame {
            plan.frame(at: time, reduced: reduced)
        }
        XCTAssertEqual(frame(9).guests.first?.stage, .entering)
        XCTAssertEqual(frame(9).staff.first?.job, .brewing)
        XCTAssertEqual(frame(12).guests.first?.stage, .ordering)
        XCTAssertEqual(frame(12).staff.first?.job, .carrying)
        XCTAssertEqual(frame(13).staff.first?.job, .serving)
        XCTAssertEqual(frame(14).guests.first?.stage, .eating)
        XCTAssertEqual(frame(16).guests.first?.stage, .chatting)
        XCTAssertEqual(frame(17).guests.first?.stage, .happy)
        XCTAssertEqual(frame(18).guests.first?.stage, .tipping)
        XCTAssertEqual(frame(19).guests.first?.stage, .leaving)
        XCTAssertFalse(frame(22).guests.contains { $0.visit.batch.tick == 8 })
        XCTAssertEqual(frame(9, reduced: true).guests.first?.point, plan.visits.first?.seat)
        XCTAssertEqual(frame(12, reduced: true).staff.first?.point, plan.stations.first?.point)
        XCTAssertEqual(frame(15, reduced: true).guests.first?.stage, .eating)
    }

    func testMissedTeaLeavesWithoutATrayAndReaderSaleStaysSeparate() throws {
        var game = GameState()
        game.furniture.append(.init(furnitureID: "armchair", column: 7, row: 2))
        XCTAssertNil(game.open())
        game.advance(40)
        XCTAssertEqual(game.report.served, 11) // Five ordinary pairs and one reader.
        let batch = try XCTUnwrap(game.serviceBatches?.last)
        XCTAssertEqual(batch.served, 2)
        XCTAssertEqual(game.serviceBatches?.count, 3)
        game.stock.removeAll()
        game.advance(8)
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .rain)
        let missed = plan.frame(at: 51, reduced: false)
        XCTAssertTrue(missed.guests.contains { $0.stage == .unavailable })
        XCTAssertTrue(missed.staff.allSatisfy { $0.order == nil })
        XCTAssertFalse(plan.frame(at: 54, reduced: false).guests.contains { $0.stage == .eating })
        XCTAssertEqual(game.report.served, 11)
        XCTAssertEqual(game.report.missed, 1) // After the opening pairs, a single guest.
        game.advance(300)
        XCTAssertNil(game.serviceBatches)
        XCTAssertTrue(ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .rain).visits.isEmpty)
    }

    func testRoutesReachAnAlcoveWithoutWalkingThroughFurnitureOrGaps() throws {
        var game = GameState()
        game.extraPlots = [.init(x: -1, y: 1), .init(x: -1, y: 2)]
        game.furniture = [
            .init(furnitureID: "wood-table", column: -2, row: 3),
            .init(furnitureID: "plant-large", column: 0, row: 3),
            .init(furnitureID: "bookshelf", column: 1, row: 4),
            .init(furnitureID: "rug", column: -1, row: 4)
        ]
        XCTAssertNil(game.open())
        game.advance(8)
        let layout = CafeLayout(game)
        let visit = try XCTUnwrap(ServicePlan(game, layout: layout, operating: true, weather: .rain).visits.first)
        XCTAssertEqual(visit.table, .init(column: -2, row: 3))
        XCTAssertTrue(CafeLayout.door.contains(Double(try XCTUnwrap(visit.path.first).x)))
        for route in [Array(visit.path.dropFirst().dropLast()), visit.delivery] {
            XCTAssertFalse(route.isEmpty)
            for point in route {
                let tile = try XCTUnwrap(layout.tile(at: point))
                XCTAssertFalse(layout.isWall(tile.column, tile.row))
                XCTAssertFalse(game.furniture.contains {
                    $0.column == tile.column && $0.row == tile.row && $0.item.category != .rugs
                })
            }
            for (a,b) in zip(route,route.dropFirst()) {
                XCTAssertTrue((abs(a.x-b.x) == 44 && a.y == b.y) || (abs(a.y-b.y) == 31 && a.x == b.x))
            }
        }
    }

    func testStoredTablesAndReaderChairsAreNeverUsedForOrdinaryVisits() throws {
        var game = GameState()
        for piece in game.furniture where piece.item.category == .tables { game.storeFurniture(piece.id) }
        game.furniture.append(.init(furnitureID: "armchair", column: 7, row: 2))
        XCTAssertNil(game.open())
        game.advance(8)
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .clear)
        // One guest collects at the counter; their companion finds no seat and leaves.
        XCTAssertEqual(plan.visits.filter { $0.server != nil }.count, 1)
        XCTAssertTrue(plan.visits.allSatisfy { $0.table == nil })
        XCTAssertEqual(game.report.served, 1)
        XCTAssertEqual(plan.frame(at: 12, reduced: false).staff.first?.job, .carrying)
    }

    func testOnlyWorkingCatsBakeAndOldSavesDoNotReplayOldSales() throws {
        var game = GameState()
        game.staff[0].resting = true
        game.staff[1].accessory = "Bow"
        game.menu = game.menu.filter { $0.id == "bun" }
        game.menu[0].name = "Maple swirls"
        XCTAssertNil(game.open())
        game.advance(8)
        game.serviceBatches = nil
        var restored = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        let layout = CafeLayout(restored)
        XCTAssertTrue(ServicePlan(restored, layout: layout, operating: true, weather: .clear).visits.isEmpty)
        restored.advance(8)
        let plan = ServicePlan(restored, layout: layout, operating: true, weather: .clear)
        let frame = plan.frame(at: 17, reduced: false)
        XCTAssertEqual(frame.staff.count, 1)
        XCTAssertEqual(frame.staff.first?.cat.appearance, .freddie)
        XCTAssertEqual(frame.staff.first?.cat.accessory, "Bow")
        XCTAssertEqual(frame.staff.first?.job, .baking)
        XCTAssertTrue(frame.description(menu: restored.menu).contains("Maple swirls"))
        XCTAssertEqual(restored.coins, 930)
        XCTAssertEqual(restored.report.served, 2)
    }

    func testDryDayGuestCollectsACoffeeToGoFromTheRealBatch() throws {
        var game = GameState()
        XCTAssertNil(game.open())
        game.advance(16)
        let batch = try XCTUnwrap(game.serviceBatches?.last)
        XCTAssertEqual(batch.tick, 16)
        XCTAssertFalse(batch.pastry)
        let layout = CafeLayout(game)
        let plan = ServicePlan(game, layout: layout, operating: true, weather: .clear)
        let visits = plan.visits.filter { $0.batch.tick == 16 }
        // Every visible guest is one settled sale; going to go never adds one.
        XCTAssertEqual(visits.count, batch.served)
        let toGo = try XCTUnwrap(visits.first)
        XCTAssertTrue(toGo.takeaway)
        XCTAssertNil(toGo.table)
        XCTAssertFalse(toGo.delivery.isEmpty)
        XCTAssertTrue(visits.dropFirst().allSatisfy { !$0.takeaway && $0.table != nil })
        func guest(_ time: Double, reduced: Bool = false) -> ServiceFrame.Guest? {
            plan.frame(at: time, reduced: reduced).guests.first { $0.visit.batch.tick == 16 && $0.visit.index == toGo.index }
        }
        XCTAssertEqual(guest(20)?.stage, .ordering)
        XCTAssertEqual(plan.frame(at: 21.2, reduced: false).staff.first { $0.order?.index == toGo.index }?.job, .serving)
        XCTAssertEqual(guest(21.5)?.stage, .collecting)
        XCTAssertTrue(plan.frame(at: 21.5, reduced: false).description(menu: game.menu).contains("Guest to go collecting"))
        XCTAssertEqual(guest(23.5)?.stage, .leaving)
        XCTAssertNil(guest(26))
        // Seated friends from the same batch are still at their table.
        XCTAssertTrue(plan.frame(at: 23.5, reduced: false).guests.contains { $0.visit.batch.tick == 16 && $0.stage == .eating })
        XCTAssertEqual(guest(21.5, reduced: true)?.point, toGo.seat)
        XCTAssertNil(guest(23.5, reduced: true))
        for wet in [WeatherKind.rain, .snow] {
            XCTAssertFalse(ServicePlan(game, layout: layout, operating: true, weather: wet).visits.contains(where: \.takeaway))
        }
        let seated = ServicePlan(game, layout: layout, operating: true, weather: .rain).visits.filter { $0.batch.tick == 16 }
        XCTAssertEqual(seated.count, visits.count)
    }

    func testCounterQueueKeepsTakeawayFriendsApart() throws {
        var game = GameState()
        for piece in game.furniture where [.tables, .chairs].contains(piece.item.category) { game.storeFurniture(piece.id) }
        XCTAssertNil(game.open())
        game.advance(40)
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .clear)
        XCTAssertFalse(plan.visits.isEmpty)
        for visit in plan.visits where visit.fulfilled { XCTAssertTrue(visit.takeaway) }
        for tick in Set(plan.visits.map(\.batch.tick)) {
            let seats = plan.visits.filter { $0.batch.tick == tick }.map(\.seat)
            XCTAssertEqual(Set(seats.map { "\($0.x),\($0.y)" }).count, seats.count)
        }
    }

    func testTrayAvoidsIdleCoworkerAndReducedPairArrivesTogether() throws {
        var game = GameState()
        XCTAssertNil(game.open())
        game.advance(8)
        let plan = ServicePlan(game, layout: CafeLayout(game), operating: true, weather: .rain)
        let route = try XCTUnwrap(plan.visits.first?.delivery)
        let idle = try XCTUnwrap(plan.stations.last?.point)
        XCTAssertFalse(route.contains(idle))
        XCTAssertEqual(plan.frame(at: 8, reduced: true).guests.count, 2)
    }
}
