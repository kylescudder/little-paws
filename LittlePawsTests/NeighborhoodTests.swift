import XCTest
@testable import AppUnderTest

final class NeighborhoodTests: XCTestCase {
    private func established() -> Neighborhood {
        var world = Neighborhood()
        world.coins = 4000
        world.locations[0].state.reputation = 80
        return world
    }
    private func managedPair() -> Neighborhood {
        var world = established()
        _ = world.expand("bookshop")
        _ = world.visit("bookshop")
        let id = world.activeGame.staff[0].id
        world.locations[world.activeIndex].state.staff[0].skill = 2
        _ = world.promote(id)
        _ = world.visit("home")
        return world
    }
    func testExpansionRequiresGoodwillAndMoneyWithoutSpendingOnFailure() {
        var world = Neighborhood()
        XCTAssertNotNil(world.expand("bookshop"))
        XCTAssertEqual(world.coins,900)
        world.locations[0].state.reputation = 80
        world.coins = 600
        XCTAssertNotNil(world.expand("bookshop"))
        XCTAssertEqual(world.locations.count,1)
        XCTAssertEqual(world.coins,600)
    }
    func testLaterExpansionStartsWithFreshIngredients() {
        var world = established()
        world.locations[0].state.day = 12
        XCTAssertNil(world.expand("bookshop"))
        let cafe = world.locations[1].state
        XCTAssertEqual(cafe.day,12)
        XCTAssertEqual(cafe.quantity("milk"),14)
        XCTAssertTrue(cafe.stock.allSatisfy { $0.expires > 12 })
    }
    func testDistinctCafeThemesAndUniqueEmployees() {
        var world = established()
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.expand("garden"))
        XCTAssertEqual(world.locations.count,3)
        XCTAssertEqual(world.locations[1].state.floorID,"planks.walnut")
        XCTAssertEqual(world.locations[2].state.floorID,"checker.sage")
        let ids = world.locations.flatMap { $0.state.staff.map(\.id) }
        XCTAssertEqual(ids.count,Set(ids).count)
        XCTAssertEqual(world.coins,2200)
        XCTAssertNotNil(world.expand("bookshop"))
        XCTAssertEqual(world.coins,2200)
    }
    func testVisitingPreservesIndependentMenusRoomsAndOneWallet() {
        var world = established()
        _ = world.expand("bookshop")
        var home = world.activeGame
        home.cafeName = "Original corner"
        home.menu[0].name = "Miso's latte"
        home.floorID = "checker.rose"
        world.activeGame = home
        _ = world.visit("bookshop")
        XCTAssertNotEqual(world.activeGame.menu[0].name,"Miso's latte")
        XCTAssertEqual(world.activeGame.floorID,"planks.walnut")
        var book = world.activeGame
        XCTAssertNil(book.buy("floor-lamp"))
        world.activeGame = book
        let purse = world.coins
        _ = world.visit("home")
        XCTAssertEqual(world.activeGame.cafeName,"Original corner")
        XCTAssertEqual(world.activeGame.floorID,"checker.rose")
        XCTAssertEqual(world.activeGame.coins,purse)
        XCTAssertEqual(world.activeGame.owned["floor-lamp",default:0],0)
    }
    func testHiringCannotCloneAnEmployedCat() {
        var world = established()
        _ = world.expand("bookshop")
        let employed = world.locations[1].state.staff[0].id
        XCTAssertNotNil(world.hire(employed))
        XCTAssertEqual(world.activeGame.staff.count,2)
    }
    func testTransfersPreserveCatIdentityAndTraining() {
        var world = established()
        _ = world.expand("bookshop")
        world.locations[0].state.staff[1].skill = 4
        world.locations[0].state.staff[1].accessory = "Bow"
        XCTAssertNil(world.transfer("freddie",to:"bookshop"))
        XCTAssertFalse(world.locations[0].state.staff.contains{$0.id=="freddie"})
        let moved = world.locations[1].state.staff.first{$0.id=="freddie"}
        XCTAssertEqual(moved?.skill,4)
        XCTAssertEqual(moved?.accessory,"Bow")
    }
    func testPromotionsRequireTrainingPayComfortWageAndCanStepDown() {
        var world = established()
        XCTAssertNotNil(world.promote("ollie"))
        world.locations[0].state.staff[0].skill = 2
        let coins = world.coins
        XCTAssertNil(world.promote("ollie"))
        XCTAssertEqual(world.coins,coins-60)
        XCTAssertEqual(world.locations[0].managerID,"ollie")
        XCTAssertEqual(world.activeGame.staff[0].role,"Manager")
        XCTAssertGreaterThanOrEqual(world.activeGame.staff[0].payBand,1)
        XCTAssertNotNil(world.promote("ollie"))
        _ = world.expand("bookshop")
        XCTAssertNotNil(world.transfer("ollie",to:"bookshop"))
        world.stepDown()
        XCTAssertNil(world.transfer("ollie",to:"bookshop"))
    }
    func testManagerOrdersOnlyMenuIngredientsWithinCumulativeBudget() {
        var world = established()
        world.locations[0].state.staff[0].skill = 2
        _ = world.promote("ollie")
        world.locations[0].state.stock = []
        world.locations[0].state.menu = [.init(id:"tea",name:"Tea",price:9)]
        world.locations[0].policy.dailyBudget = 20
        world.locations[0].policy.stockTarget = 20
        let coins = world.coins
        world.prepareManager(at:0)
        XCTAssertEqual(world.activeGame.quantity("tea"),10)
        XCTAssertEqual(world.coins,coins-20)
        XCTAssertEqual(world.locations[0].managerReport?.spent,20)
        XCTAssertEqual(world.activeGame.quantity("beans"),0)
        world.prepareManager(at:0)
        XCTAssertEqual(world.coins,coins-20)
        XCTAssertEqual(world.locations[0].managerReport?.spent,20)
    }
    func testManagerRespectsCapacityPendingStockAndZeroBudget() {
        var world = established()
        world.locations[0].state.staff[0].skill = 2
        _ = world.promote("ollie")
        world.locations[0].state.stock = []
        world.locations[0].state.menu = [.init(id:"tea",name:"Tea",price:9)]
        world.locations[0].policy.dailyBudget = 0
        world.prepareManager(at:0)
        XCTAssertEqual(world.activeGame.stored,0)
        world.locations[0].policy.dailyBudget = 100
        world.locations[0].state.deliveries = [.init(ingredient:"tea",quantity:12,arrival:2,quality:2)]
        world.prepareManager(at:0)
        XCTAssertEqual(world.activeGame.stored,0)
        XCTAssertEqual(world.activeGame.pending,12)
        world.locations[0].state.stock = [.init(ingredient:"beans",quantity:128,expires:4,quality:1)]
        world.locations[0].policy.stockTarget = 25
        world.prepareManager(at:0)
        XCTAssertLessThanOrEqual(world.activeGame.stored+world.activeGame.pending,140)
    }
    func testPremiumManagerBuysLocalBridgeAndFutureDelivery() {
        var world = established()
        world.locations[0].state.staff[0].skill = 2
        _ = world.promote("ollie")
        world.locations[0].state.stock = []
        world.locations[0].state.menu = [.init(id:"tea",name:"Tea",price:9)]
        world.locations[0].policy.premiumSupplier = true
        world.prepareManager(at:0)
        XCTAssertEqual(world.activeGame.quantity("tea"),5)
        XCTAssertEqual(world.activeGame.pending,12)
        XCTAssertNil(world.openDay())
    }
    func testManagerAssignsFavouriteJobsAndGivesTiredCatsPaidRest() {
        var world = established()
        world.locations[0].state.staff[0].skill = 2
        _ = world.promote("ollie")
        world.locations[0].state.staff[0].resting = true
        world.locations[0].state.staff[1].energy = 25
        world.locations[0].state.staff[1].role = "Host"
        world.prepareManager(at:0)
        XCTAssertFalse(world.activeGame.staff[0].resting)
        XCTAssertTrue(world.activeGame.staff[1].resting)
        XCTAssertEqual(world.activeGame.staff[1].role,"Baker")
        XCTAssertNil(world.openDay())
        world.advance(300)
        XCTAssertEqual(world.activeGame.report.wages,world.activeGame.payroll)
        XCTAssertEqual(world.activeGame.staff[1].energy,100)
    }
    func testManagedCafeServesOffscreenOnSameClockAndSharedWallet() {
        var world = managedPair()
        let initial = world.coins
        XCTAssertNil(world.openDay())
        world.advance(24)
        XCTAssertGreaterThan(world.locations[0].state.report.served,0)
        XCTAssertGreaterThan(world.locations[1].state.report.served,0)
        XCTAssertEqual(world.locations[0].state.tick,24)
        XCTAssertEqual(world.locations[1].state.tick,24)
        XCTAssertEqual(world.coins,initial+world.locations.reduce(0){$0+$1.state.report.revenue})
        _ = world.visit("bookshop")
        world.advance(276)
        XCTAssertEqual(world.phase,.review)
        XCTAssertTrue(world.locations.allSatisfy{$0.state.phase == .review})
        let expected = initial+world.locations.reduce(0){$0+$1.state.report.revenue-$1.state.report.wages-$1.state.report.upkeep}
        XCTAssertEqual(world.coins,expected)
        world.nextDay()
        XCTAssertTrue(world.locations.allSatisfy{$0.state.day==2 && $0.state.phase == .preparation})
    }
    func testUnmanagedCafeTakesPaidRestInsteadOfRunningOffscreen() {
        var world = established()
        _ = world.expand("bookshop")
        XCTAssertNil(world.openDay())
        world.advance(300)
        XCTAssertEqual(world.locations[1].state.report.served,0)
        XCTAssertEqual(world.locations[1].state.report.wages,world.locations[1].state.payroll)
        XCTAssertTrue(world.locations[1].state.staff.allSatisfy{$0.energy==100})
    }
    func testDisablingDelegationOrAutomaticOpeningIsRespected() {
        for disableAll in [true,false] {
            var world = managedPair()
            if disableAll { world.locations[1].policy.enabled = false }
            else { world.locations[1].policy.openAutomatically = false }
            _ = world.openDay()
            world.advance(24)
            XCTAssertEqual(world.locations[1].state.report.served,0)
        }
    }
    func testInvalidOpeningDoesNotStartOtherCafes() {
        var world = managedPair()
        world.locations[0].state.stock = []
        XCTAssertNotNil(world.openDay())
        XCTAssertEqual(world.phase,.preparation)
        XCTAssertTrue(world.locations.allSatisfy{$0.state.phase == .preparation})
        XCTAssertNotNil(world.visit("missing"))
    }
    func testExpansionAndTransfersAreBlockedDuringService() {
        var world = managedPair()
        _ = world.openDay()
        XCTAssertNotNil(world.expand("garden"))
        XCTAssertNotNil(world.transfer("freddie",to:"bookshop"))
        XCTAssertNotNil(world.promote("ollie"))
    }
    func testMilestoneRewardsAreGrantedOnceAndPlayContinues() {
        var world = managedPair()
        _ = world.expand("garden")
        _ = world.openDay()
        world.advance(300)
        XCTAssertTrue(world.milestones.contains("three-cafes"))
        XCTAssertEqual(world.milestones.filter{$0=="three-cafes"}.count,1)
        world.nextDay()
        _ = world.openDay()
        world.advance(300)
        XCTAssertEqual(world.milestones.filter{$0=="three-cafes"}.count,1)
        XCTAssertEqual(world.activeGame.day,2)
    }
    func testRegularFriendshipAwardsOwnedArtOnceAfterThreeVisits() {
        var world = managedPair()
        world.locations[0].state.staff[0].skill = 2
        _ = world.promote("ollie")
        for _ in 0..<4 {
            XCTAssertNil(world.openDay())
            world.advance(300)
            world.nextDay()
        }
        XCTAssertEqual(world.locations[0].regularVisits,4)
        XCTAssertTrue(world.locations[0].regularGiftGiven)
        XCTAssertEqual(world.locations[0].state.owned["gallery-trio"],1)
        XCTAssertEqual(world.locations[0].friendship,"Part of the family")
    }
    func testTiredManagerCanRestWhenAnotherCatCanCover() {
        var world = established()
        world.locations[0].state.staff[0].skill = 2
        _ = world.promote("ollie")
        world.locations[0].state.staff[0].energy = 20
        world.prepareManager(at:0)
        XCTAssertTrue(world.activeGame.staff[0].resting)
        XCTAssertFalse(world.activeGame.staff[1].resting)
    }
    func testWorldRoundTripKeepsManagerPoliciesAndAllIndependentCafes() throws {
        var world = managedPair()
        _ = world.expand("garden")
        world.locations[1].policy.dailyBudget = 80
        _ = world.openDay()
        world.advance(16)
        let restored = try JSONDecoder().decode(Neighborhood.self,from:JSONEncoder().encode(world))
        XCTAssertEqual(restored.locations.count,3)
        XCTAssertEqual(restored.locations[1].policy.dailyBudget,80)
        XCTAssertEqual(restored.locations[1].managerID,world.locations[1].managerID)
        XCTAssertEqual(restored.coins,world.coins)
        XCTAssertEqual(restored.tick,16)
    }
}

@MainActor final class NeighborhoodPersistenceTests: XCTestCase {
    func testLegacyCafeSaveMigratesWithoutLosingPlayerWork() throws {
        let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        var legacy = GameState()
        legacy.cafeName = "My lovely old café"
        legacy.coins = 1234
        // The original catalogue saved pieces by category index, floors by name and walls by title.
        legacy.floorID = "rose"
        legacy.wallpaper = "Sage stripe"
        legacy.owned["Lamps-1"] = 1
        legacy.furniture = [.init(furnitureID: "Tables-3", column: 5, row: 4), .init(furnitureID: "Lamps-0", column: 8, row: 2), .init(furnitureID: "Wall art-5", column: 0, row: 0)]
        _ = legacy.open()
        legacy.advance(40)
        try JSONEncoder().encode(legacy).write(to:url)
        let store = GameStore(saveURL:url)
        XCTAssertNil(store.saveWarning)
        XCTAssertEqual(store.neighborhood.locations.count,1)
        XCTAssertEqual(store.game.cafeName,legacy.cafeName)
        XCTAssertEqual(store.game.coins,legacy.coins)
        XCTAssertEqual(store.game.floorID,"checker.rose")
        XCTAssertEqual(store.game.wallpaper,"pinstripe.sage")
        XCTAssertEqual(store.game.owned["floor-lamp"],1)
        XCTAssertNil(store.game.owned["Lamps-1"])
        XCTAssertEqual(store.game.furniture.map(\.furnitureID),["stone-table","floor-lamp","gallery-trio"])
        XCTAssertEqual(store.game.furniture.map(\.look),[.init(style:"terrazzo",palette:"pink"),.init(style:"mushroom",palette:"terracotta"),.init(style:"drawings",palette:"walnut")])
        XCTAssertEqual(store.game.furniture.map { "\($0.column),\($0.row)" },["5,4","8,2","0,0"])
        XCTAssertEqual(store.game.tick,40)
        XCTAssertTrue(store.paused)
        store.save()
        let migrated = try JSONDecoder().decode(Neighborhood.self,from:Data(contentsOf:url))
        XCTAssertEqual(migrated.version,2)
    }
    func testWholeNeighborhoodRestoresPausedWithoutOfflineProgress() throws {
        let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        let store = GameStore(saveURL:url)
        store.neighborhood.coins = 3000
        store.game.reputation = 80
        store.manage { $0.expand("bookshop") }
        store.open()
        store.neighborhood.advance(24)
        store.save()
        let loaded = GameStore(saveURL:url)
        XCTAssertEqual(loaded.neighborhood.locations.count,2)
        XCTAssertEqual(loaded.neighborhood.tick,24)
        XCTAssertTrue(loaded.paused)
        loaded.tick()
        XCTAssertEqual(loaded.neighborhood.tick,24)
    }
}
