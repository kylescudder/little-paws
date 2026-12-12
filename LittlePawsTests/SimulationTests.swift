import XCTest
@testable import AppUnderTest

final class SimulationTests: XCTestCase {
    func testOpeningRequiresStockAndWorkingStaff() {
        var game = GameState()
        for index in game.staff.indices { game.staff[index].resting = true }
        XCTAssertNotNil(game.open())
        XCTAssertEqual(game.phase,.preparation)
        game.staff[0].resting = false
        game.stock=[]
        XCTAssertNotNil(game.open())
        XCTAssertEqual(game.phase,.preparation)
    }
    func testDayConsumesIngredientsEarnsRevenueAndPaysEveryCat() {
        var game = GameState()
        let initialCoins = game.coins
        let initialStock = game.stored
        XCTAssertNil(game.open())
        game.advance(300)
        XCTAssertEqual(game.phase,.review)
        XCTAssertGreaterThan(game.report.served,0)
        XCTAssertLessThan(game.stored,initialStock)
        XCTAssertEqual(game.report.wages,game.payroll)
        XCTAssertEqual(game.coins,initialCoins+game.report.revenue-game.report.wages-game.report.upkeep)
        XCTAssertTrue(game.stock.allSatisfy{$0.quantity>=0})
    }
    func testAdvancingPreparationOrReviewDoesNothing() {
        var game = GameState()
        game.advance(900)
        XCTAssertEqual(game.tick,0)
        _ = game.open()
        game.advance(900)
        XCTAssertEqual(game.tick,300)
        let coins=game.coins
        game.advance(900)
        XCTAssertEqual(game.coins,coins)
    }
    func testClosingCannotChargePayrollTwice() {
        var game=GameState()
        _ = game.open()
        game.close()
        let balance=game.coins
        game.close()
        XCTAssertEqual(game.coins,balance)
    }
    func testSafetyFundPreventsBankruptcyAndStillPaysStaff() {
        var game=GameState()
        game.coins=0
        _ = game.open()
        game.close()
        XCTAssertEqual(game.coins,200)
        XCTAssertGreaterThan(game.report.grant,0)
        XCTAssertEqual(game.report.wages,game.payroll)
    }
    func testLocalDeliveryIsImmediateAndChargedExactly() {
        var game=GameState()
        let quantity=game.quantity("beans")
        let coins=game.coins
        XCTAssertNil(game.order("beans",quantity:5,artisan:false))
        XCTAssertEqual(game.quantity("beans"),quantity+5)
        XCTAssertEqual(game.coins,coins-15)
        XCTAssertEqual(game.report.supplies,15)
    }
    func testArtisanDeliveryArrivesNextDayWithFreshShelfLife() {
        var game=GameState()
        let quantity=game.quantity("beans")
        XCTAssertNil(game.order("beans",quantity:5,artisan:true))
        XCTAssertEqual(game.quantity("beans"),quantity)
        XCTAssertEqual(game.deliveries.count,1)
        _ = game.open()
        game.close()
        game.nextDay()
        XCTAssertEqual(game.quantity("beans"),quantity+5)
        XCTAssertTrue(game.deliveries.isEmpty)
        XCTAssertTrue(game.stock.contains{$0.ingredient=="beans" && $0.quality==2 && $0.expires==7})
    }
    func testCapacityIncludesPendingDeliveries() {
        var game=GameState()
        game.coins=10000
        XCTAssertNil(game.order("beans",quantity:50,artisan:true))
        let coins=game.coins
        XCTAssertNotNil(game.order("beans",quantity:10,artisan:false))
        XCTAssertEqual(game.coins,coins)
        XCTAssertLessThanOrEqual(game.stored+game.pending,game.capacity)
    }
    func testUnaffordableOrdersDoNotMutateState() {
        var game=GameState()
        game.coins=0
        let stock=game.stored
        XCTAssertNotNil(game.order("beans",quantity:5,artisan:false))
        XCTAssertEqual(game.stored,stock)
        XCTAssertEqual(game.report.supplies,0)
    }
    func testStockExpiresAndIsRecordedAsCompost() {
        var game=GameState()
        game.stock=[.init(ingredient:"milk",quantity:4,expires:2,quality:1),.init(ingredient:"tea",quantity:5,expires:7,quality:1)]
        _ = game.open()
        game.close()
        game.nextDay()
        XCTAssertEqual(game.quantity("milk"),0)
        XCTAssertEqual(game.quantity("tea"),5)
        XCTAssertEqual(game.history.last?.waste,4)
    }
    func testOldestIngredientBatchIsUsedFirst() {
        var game=GameState()
        game.menu=[.init(id:"tea",name:"Tea",price:9)]
        game.stock=[.init(ingredient:"tea",quantity:3,expires:6,quality:1),.init(ingredient:"tea",quantity:3,expires:2,quality:1)]
        _ = game.open()
        game.advance(8)
        XCTAssertEqual(game.stock.first(where:{$0.expires==2})?.quantity,1)
        XCTAssertEqual(game.stock.first(where:{$0.expires==6})?.quantity,3)
    }
    func testPremiumIngredientsEarnAdditionalGoodwill() {
        var ordinary=GameState()
        ordinary.menu=[.init(id:"tea",name:"Tea",price:9)]
        ordinary.stock=[.init(ingredient:"tea",quantity:20,expires:6,quality:1)]
        var premium=ordinary
        premium.stock[0].quality=2
        _ = ordinary.open(); _ = premium.open()
        ordinary.advance(8); premium.advance(8)
        XCTAssertEqual(premium.reputation,ordinary.reputation*2)
    }
    func testHighPricesReduceDemand() {
        var fair=GameState()
        fair.menu=[.init(id:"tea",name:"Tea",price:9)]
        fair.stock=[.init(ingredient:"tea",quantity:100,expires:6,quality:1)]
        var expensive=fair
        expensive.menu[0].price=25
        _ = fair.open(); _ = expensive.open()
        fair.advance(80); expensive.advance(80)
        XCTAssertLessThan(expensive.report.served,fair.report.served)
        XCTAssertGreaterThan(expensive.report.missed,0)
    }
    func testPaidRestRestoresEnergyAndStillPaysWages() {
        var game=GameState()
        game.staff[1].resting=true
        game.staff[1].energy=30
        _ = game.open()
        game.advance(300)
        XCTAssertEqual(game.staff[1].energy,100)
        XCTAssertEqual(game.report.wages,game.staff.reduce(0){$0+$1.wage})
    }
    func testTrainingCostsCoinsIncreasesSkillAndRecordsInvestment() {
        var game=GameState()
        XCTAssertNil(game.train("ollie"))
        XCTAssertEqual(game.staff[0].skill,2)
        XCTAssertEqual(game.coins,855)
        XCTAssertEqual(game.report.investments,45)
        game.staff[0].skill=5
        XCTAssertNotNil(game.train("ollie"))
        XCTAssertEqual(game.coins,855)
    }
    func testHiringDoesNotDuplicateCats() {
        var game=GameState()
        game.reputation=12
        XCTAssertNil(game.hire("eddie"))
        XCTAssertEqual(game.staff.count,3)
        XCTAssertNotNil(game.hire("eddie"))
        XCTAssertEqual(game.staff.count,3)
    }
    func testDecorPurchasePlacementStorageConservesOwnership() {
        var game=GameState()
        let id="floor-lamp"
        let price=Furniture.find(id).price
        XCTAssertNil(game.buy(id))
        XCTAssertEqual(game.coins,900-price)
        XCTAssertEqual(game.owned[id],1)
        XCTAssertNil(game.place(id,column:7,row:3))
        XCTAssertEqual(game.owned[id],0)
        let placed=game.furniture.last!
        game.storeFurniture(placed.id)
        XCTAssertEqual(game.owned[id],1)
        XCTAssertEqual(game.coins,900-price)
    }
    func testPlacementRejectsOccupiedTilesWalkwaysAndInvalidWalls() {
        var game=GameState()
        game.owned["floor-lamp"]=3
        XCTAssertNotNil(game.place("floor-lamp",column:2,row:2))
        XCTAssertNotNil(game.place("floor-lamp",column:3,row:1))
        XCTAssertNotNil(game.place("floor-lamp",column:3,row:0))
        XCTAssertNotNil(game.place("floor-lamp",column:10,row:3))
        XCTAssertEqual(game.owned["floor-lamp"],3)
        game.owned["framed-print"]=1
        XCTAssertNotNil(game.place("framed-print",column:3,row:3))
        XCTAssertNil(game.place("framed-print",column:6,row:0))
    }
    func testCannotOrderHireOrDecorateDuringService() {
        var game=GameState()
        _ = game.open()
        XCTAssertNotNil(game.order("beans",quantity:5,artisan:false))
        XCTAssertNotNil(game.hire("eddie"))
        XCTAssertNotNil(game.buy("floor-lamp"))
        XCTAssertNotNil(game.train("ollie"))
    }
    func testProgressionAddsRecipesAtNextMorning() {
        var game=GameState()
        game.reputation=24
        _ = game.open()
        game.close()
        game.nextDay()
        XCTAssertTrue(game.menu.contains{$0.id=="cake"})
        XCTAssertTrue(game.menu.contains{$0.id=="cocoa"})
        XCTAssertFalse(game.menu.contains{$0.id=="cookie"})
    }
    func testKindnessEventHasSafeAutomaticDefault() {
        var game=GameState()
        _ = game.open()
        game.advance(100)
        XCTAssertNotNil(game.event)
        game.advance(30)
        XCTAssertNil(game.event)
        XCTAssertTrue(game.journal.contains{$0.contains("rainy day")})
    }
    func testSaveRoundTripPreservesWholeCafe() throws {
        var game=GameState()
        game.cafeName="The Tiny Teapot"
        game.floorID="checker.rose"
        game.reputation=12
        _ = game.hire("eddie")
        _ = game.order("beans",quantity:5,artisan:true)
        _ = game.buy("floor-lamp")
        _ = game.place("floor-lamp",column:7,row:3)
        _ = game.open()
        game.advance(16)
        let restored=try JSONDecoder().decode(GameState.self,from:JSONEncoder().encode(game))
        XCTAssertEqual(restored.cafeName,game.cafeName)
        XCTAssertEqual(restored.floorID,game.floorID)
        XCTAssertEqual(restored.coins,game.coins)
        XCTAssertEqual(restored.furniture.count,game.furniture.count)
        XCTAssertEqual(restored.deliveries.count,1)
        XCTAssertEqual(restored.tick,16)
        XCTAssertEqual(restored.staff.count,3)
    }
    func testCatalogueHasBroadCustomizationAndNoDuplicateIDs() {
        XCTAssertGreaterThanOrEqual(Furniture.all.reduce(0){$0+$1.looks},1000)
        XCTAssertEqual(Set(Furniture.all.map(\.id)).count,Furniture.all.count)
        XCTAssertGreaterThanOrEqual(FloorStyle.all.count,7)
        for category in DecorCategory.allCases { XCTAssertGreaterThanOrEqual(Furniture.all.filter{$0.category==category}.count,2) }
    }
}

@MainActor final class PersistenceTests: XCTestCase {
    func testContinuingOlderFirstDaySavesLeavesTutorialOff() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        for save in try [JSONEncoder().encode(GameState()), JSONEncoder().encode(Neighborhood())] {
            try save.write(to: url)
            let store = GameStore(saveURL: url)
            XCTAssertTrue(store.hasStarted)
            store.enterCafe()
            XCTAssertNil(store.neighborhood.firstDayGuide)
        }
    }

    func testGuideSurvivesFailedOpeningAndEndsAfterReview() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let store = GameStore(saveURL: url)
        store.enterCafe()
        for panel in [GamePanel.menu, .pantry, .team, .decorate] { store.visitedPanel(panel) }
        for index in store.game.staff.indices { store.game.staff[index].resting = true }
        store.open()
        XCTAssertEqual(store.game.phase, .preparation)
        XCTAssertNotNil(store.message)
        let restored = GameStore(saveURL: url)
        let guide = try XCTUnwrap(restored.neighborhood.firstDayGuide)
        XCTAssertEqual(guide.preparationTip(game: restored.game, panel: nil).target, .panel(.team))
        restored.game.staff[0].resting = false
        for index in restored.game.menu.indices { restored.game.menu[index].enabled = false }
        XCTAssertEqual(guide.preparationTip(game: restored.game, panel: nil).target, .panel(.menu))
        restored.game.menu[0].enabled = true
        XCTAssertEqual(guide.preparationTip(game: restored.game, panel: nil).target, .open)
        restored.open()
        restored.speed = 4
        for _ in 0..<75 { restored.tick() }
        let evening = GameStore(saveURL: url)
        XCTAssertEqual(evening.game.phase, .review)
        XCTAssertNotNil(evening.neighborhood.firstDayGuide)
        evening.nextDay()
        XCTAssertNil(GameStore(saveURL: url).neighborhood.firstDayGuide)
    }

    func testStoreSavesAndResumesServicePaused() throws {
        let url=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        let store=GameStore(saveURL:url)
        XCTAssertFalse(store.hasStarted)
        store.enterCafe()
        XCTAssertTrue(GameStore(saveURL:url).hasStarted)
        store.game.cafeName="Saved paws"
        store.open()
        store.game.advance(20)
        store.save()
        let restored=GameStore(saveURL:url)
        XCTAssertEqual(restored.game.cafeName,"Saved paws")
        XCTAssertEqual(restored.game.tick,20)
        XCTAssertTrue(restored.paused)
        restored.tick()
        XCTAssertEqual(restored.game.tick,20)
    }
    func testCorruptSaveIsPreservedAndNeverSilentlyOverwritten() throws {
        let url=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        let original=Data("corrupt save".utf8)
        try original.write(to:url)
        let store=GameStore(saveURL:url)
        XCTAssertNotNil(store.saveWarning)
        XCTAssertFalse(store.hasStarted)
        store.enterCafe()
        store.save()
        XCTAssertEqual(try Data(contentsOf:url),original)
    }
}
