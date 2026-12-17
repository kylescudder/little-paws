import XCTest
@testable import AppUnderTest

final class RecipeBookTests: XCTestCase {
    private func morning(_ game: inout GameState, season: CafeSeason? = nil) {
        game.phase = .review
        game.nextDay(season: season)
    }
    private func stocked(_ game: inout GameState, _ amount: Int = 60) {
        game.stock = Ingredient.all.map { StockBatch(ingredient: $0.id, quantity: amount, expires: game.day + 9, quality: 1) }
    }

    // MARK: Catalogue and discovery

    func testTheOriginalSixRecipesKeepTheirIdsNamesPricesAndLevels() {
        let originals = Recipe.all.prefix(6).map { "\($0.id)|\($0.name)|\($0.price)|\($0.unlock)" }
        XCTAssertEqual(originals, ["latte|Cloud latte|14|1", "bun|Pawprint bun|15|1", "tea|Garden tea|9|1",
                                   "cake|Strawberry cloud|23|2", "cocoa|Sleepy cocoa|15|3", "cookie|Moon cookie|13|4"])
        XCTAssertEqual(Recipe.all.count, 30)
        XCTAssertEqual(Set(Recipe.all.map(\.id)).count, 30)
        XCTAssertEqual(GameState().menu.map(\.id), ["latte", "bun", "tea"])
        // The opening pantry is matched to the starting menu (see PlanningTests), but
        // still holds only the six staple ingredients.
        let staples = Set(Ingredient.staples.map(\.id))
        XCTAssertTrue(Set(GameState().stock.map(\.ingredient)).isSubset(of: staples), "A new café still starts with staple ingredients only")
        XCTAssertEqual(GameState().stored, 90)
    }

    func testEveryChapterHasVarietyAndEveryIngredientExists() {
        for chapter in RecipeChapter.allCases {
            XCTAssertGreaterThanOrEqual(Recipe.all.filter { $0.chapter == chapter }.count, 4, chapter.rawValue)
        }
        let ingredients = Set(Ingredient.all.map(\.id))
        for recipe in Recipe.all { XCTAssertTrue(Set(recipe.ingredients.keys).isSubset(of: ingredients), recipe.id) }
        XCTAssertEqual(Set(Recipe.seasons.values).count, 4, "A seasonal treat for every season")
        for pairing in RecipePairing.all {
            XCTAssertTrue(Recipe.find(pairing.drink)?.isDrink == true, pairing.name)
            XCTAssertTrue(Recipe.find(pairing.food)?.isDrink == false, pairing.name)
        }
        XCTAssertTrue(Recipe.all.filter { !$0.isDrink }.allSatisfy { !RecipePairing.involving($0.id).isEmpty }, "Every bite has a drink to pair with")
    }

    func testDiscoveriesPaceEvenAWealthyCafeWithoutChangingItsMenu() {
        var game = GameState()
        game.menu[0].name = "Misty morning"
        game.menu[0].price = 18
        game.menu[0].enabled = false
        game.reputation = 1000
        for day in 2...26 {
            morning(&game)
            XCTAssertEqual(game.menu.count, day + 4, "One new page each morning from day 3")
        }
        XCTAssertEqual(game.menu[0].name, "Misty morning")
        XCTAssertEqual(game.menu[0].price, 18)
        XCTAssertEqual(game.menu.filter(\.enabled).map(\.id), ["bun", "tea", "cake", "cocoa", "cookie"],
                       "Original recipes still join switched on; new pages wait for the player")
        XCTAssertEqual(Set(game.menu.map(\.id)), Set(Recipe.all.map(\.id)))
        XCTAssertTrue(game.journal.contains("A new page for the recipe book: Gingerbread cat. Add it to the menu whenever you like."))
    }

    func testOriginalRecipesStillUnlockByLevelAndNewPagesNeedGoodwill() {
        var game = GameState()
        game.reputation = 30
        morning(&game)
        XCTAssertEqual(game.menu.map(\.id), ["latte", "bun", "tea", "cake", "cocoa"], "Level 3 the next morning, as before")
        game.day = 9
        game.reputation = 5
        morning(&game)
        XCTAssertEqual(game.menu.count, 5, "A quiet café discovers new recipes once neighbours know it")
        XCTAssertEqual(game.discoveryHint(Recipe.find("iced-latte")!), "Needs 12 goodwill")
        game.reputation = 400
        morning(&game)
        morning(&game)
        XCTAssertEqual(game.menu.suffix(3).map(\.id), ["cookie", "iced-latte", "scone"], "Catch-up is still one page a morning")
        XCTAssertFalse(game.menu.last!.enabled)
    }

    // MARK: Mastery, specials, signatures and pairings

    func testPracticeEarnsMasteryTipsWithoutChangingThePrice() {
        var game = GameState()
        game.menu = [.init(id: "tea", name: "Morning tea", price: 9)]
        stocked(&game)
        game.recipeBook = RecipeBook(practice: ["tea": 14])
        XCTAssertEqual(game.mastery(of: "tea"), .new)
        XCTAssertNil(game.open())
        game.advance(8)
        let first = game.report.served
        XCTAssertGreaterThan(first, 1)
        XCTAssertEqual(game.mastery(of: "tea"), .practised)
        XCTAssertEqual(game.report.revenue, 9 + (first - 1) * 10, "The first portion reaches Practised; later guests tip one coin")
        XCTAssertEqual(game.report.tips, first - 1)
        XCTAssertEqual(game.menu[0].price, 9)
        XCTAssertEqual(game.practice(of: "tea"), 14 + first)
    }

    func testMasteryThresholdsGrowAcrossManyDays() {
        XCTAssertEqual(RecipeMastery(practice: 0), .new)
        XCTAssertEqual(RecipeMastery(practice: 15), .practised)
        XCTAssertEqual(RecipeMastery(practice: 49), .practised)
        XCTAssertEqual(RecipeMastery(practice: 50), .confident)
        XCTAssertEqual(RecipeMastery(practice: 120), .mastered)
        XCTAssertNil(RecipeMastery.mastered.next)
    }

    func testDailySpecialIsDeterministicDoublesPracticeAndIsOrderedMore() {
        var game = GameState()
        stocked(&game)
        morning(&game, season: .autumn)
        let special = try! XCTUnwrap(game.todaysSpecial)
        var twin = GameState()
        stocked(&twin)
        morning(&twin, season: .autumn)
        XCTAssertEqual(twin.todaysSpecial, special)
        XCTAssertTrue(game.isDiscovered(special))
        XCTAssertTrue(game.journal.contains { $0.hasPrefix("Today's special on the chalkboard") })
        let enabled = game.menu.filter(\.enabled)
        XCTAssertEqual(game.orderRotation(enabled).count, enabled.count + 1)
        XCTAssertEqual(game.practise(special), 0)
        XCTAssertEqual(game.practice(of: special), 2)
        game.day += 1
        XCTAssertNil(game.todaysSpecial, "Yesterday's special is rubbed off the board")
    }

    func testSpecialsTeachUnmasteredRecipesAndFavourInSeasonTreats() {
        var game = GameState()
        game.menu = [.init(id: "latte", name: "Latte", price: 14), .init(id: "harvest", name: "Harvest pie", price: 29, enabled: false)]
        game.recipeBook = RecipeBook(practice: ["latte": 200, "bun": 200, "tea": 200])
        for _ in 0..<6 {
            morning(&game, season: .spring)
            XCTAssertEqual(game.todaysSpecial, "harvest", "Mastered dishes make way for ones still being learned")
        }
        game.recipeBook = RecipeBook()
        var spring = game, autumn = game
        var counts = (spring: 0, autumn: 0)
        for _ in 0..<12 {
            morning(&spring, season: .spring); morning(&autumn, season: .autumn)
            if spring.todaysSpecial == "harvest" { counts.spring += 1 }
            if autumn.todaysSpecial == "harvest" { counts.autumn += 1 }
        }
        XCTAssertGreaterThan(counts.autumn, counts.spring, "The harvest pie is chalked up more often in autumn")
    }

    func testSignatureNeedsPracticeBuildsGoodwillAndSurvivesSaving() throws {
        var game = GameState()
        game.menu = [.init(id: "bun", name: "Maple swirl", price: 15)]
        stocked(&game)
        XCTAssertEqual(game.setSignature("bun"), "Serve Pawprint bun 15 times so the cats know it by heart.")
        XCTAssertEqual(game.setSignature("quiche"), "Discover this recipe first.")
        game.recipeBook = RecipeBook(practice: ["bun": 15])
        XCTAssertNil(game.setSignature("bun"))
        XCTAssertEqual(game.signatureDish, "bun")
        XCTAssertTrue(game.journal[0].hasPrefix("Maple swirl is our signature dish"))
        var plain = game
        XCTAssertNil(plain.setSignature(nil))
        XCTAssertNil(game.open()); XCTAssertNil(plain.open())
        game.advance(8); plain.advance(8)
        XCTAssertEqual(game.report.served, plain.report.served)
        XCTAssertEqual(game.reputation, plain.reputation + game.report.served, "One extra goodwill per signature order")
        let restored = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(restored.recipeBook, game.recipeBook)
        XCTAssertEqual(restored.menu[0].name, "Maple swirl")
        game.phase = .service
        XCTAssertEqual(game.setSignature(nil), "Choose a signature dish before opening.")
    }

    func testLearnedPairingAddsAPlateToTheSameVisit() {
        var game = GameState()
        game.menu = [.init(id: "latte", name: "Latte", price: 14), .init(id: "bun", name: "Bun", price: 15)]
        stocked(&game)
        var unpractised = game
        game.recipeBook = RecipeBook(practice: ["latte": 15, "bun": 15])
        unpractised.recipeBook = RecipeBook(practice: ["latte": 15])
        XCTAssertEqual(game.learnedPairings.map(\.name), ["Morning paws"])
        XCTAssertTrue(unpractised.learnedPairings.isEmpty)
        XCTAssertNil(game.open()); XCTAssertNil(unpractised.open())
        game.advance(40); unpractised.advance(40)
        let pairs = try! XCTUnwrap(game.report.pairings)
        XCTAssertGreaterThan(pairs, 0)
        XCTAssertNil(unpractised.report.pairings)
        XCTAssertEqual(game.report.served, unpractised.report.served, "A pairing is one more plate, not another guest")
        XCTAssertLessThan(game.quantity("milk"), unpractised.quantity("milk"), "Paired plates use real stock")
        XCTAssertGreaterThan(game.report.revenue, unpractised.report.revenue)
        XCTAssertEqual(RecipeReportNote(report: game.report).text, "Practised recipes earned \(game.report.tips!) coins in tips · \(pairs) perfect pairings")
    }

    func testPairingSkipsAPartnerThatIsOffTheMenuOrOutOfStock() {
        var game = GameState()
        game.menu = [.init(id: "latte", name: "Latte", price: 14), .init(id: "bun", name: "Bun", price: 15, enabled: false)]
        stocked(&game)
        game.recipeBook = RecipeBook(practice: ["latte": 15, "bun": 15])
        XCTAssertNil(game.pairingAddOn(for: "latte"))
        game.menu[1].enabled = true
        XCTAssertEqual(game.pairingAddOn(for: "latte")?.recipe.id, "bun")
        game.stock.removeAll { $0.ingredient == "flour" }
        XCTAssertNil(game.pairingAddOn(for: "latte"))
    }

    // MARK: Integration with sourcing, managers, readers and saves

    func testPantryShowsNewIngredientsOnceARecipeNeedsThem() {
        var game = GameState()
        XCTAssertEqual(game.pantryIngredients.map(\.id), Ingredient.staples.map(\.id))
        game.menu.append(.init(id: "quiche", name: "Garden quiche", price: 26, enabled: false))
        XCTAssertEqual(Set(game.pantryIngredients.map(\.id)), Set(Ingredient.staples.map(\.id) + ["eggs", "cheese", "herbs"]))
        XCTAssertNil(game.order("apple", quantity: 5, artisan: false), "Any ingredient can still be ordered")
        XCTAssertTrue(game.pantryIngredients.contains { $0.id == "apple" })
    }

    func testManagerSourcesNewIngredientsWithinCapacity() {
        var world = Neighborhood()
        world.locations[0].state.staff[0].skill = 2
        XCTAssertNil(world.promote("ollie"))
        world.locations[0].state.stock = []
        world.locations[0].state.menu = [.init(id: "quiche", name: "Garden quiche", price: 26), .init(id: "harvest", name: "Harvest pie", price: 29)]
        world.locations[0].policy.dailyBudget = 500
        world.prepareManager(at: 0)
        let game = world.activeGame
        for id in ["flour", "eggs", "cheese", "herbs", "apple", "spice"] { XCTAssertEqual(game.quantity(id), 12, id) }
        XCTAssertLessThanOrEqual(game.stored + game.pending, game.capacity)
        XCTAssertNil(world.openDay())
    }

    func testReadersOrderOtherDiscoveredWarmDrinksAndTheSignatureFirst() {
        var game = GameState()
        game.furniture.append(.init(furnitureID: "armchair", column: 7, row: 2))
        game.menu = [.init(id: "chai", name: "Cosy chai", price: 19), .init(id: "iced-tea", name: "Iced berry tea", price: 16)]
        stocked(&game)
        var noNook = game
        noNook.furniture.removeLast()
        XCTAssertEqual(game.readerPreferences(0), ["cocoa", "latte", "tea", "chai"], "Iced drinks are not for reading")
        XCTAssertNil(game.open()); XCTAssertNil(noNook.open())
        game.advance(GameState.readerArrival(0)); noNook.advance(GameState.readerArrival(0))
        XCTAssertEqual(game.practice(of: "chai"), noNook.practice(of: "chai") + 1, "The reader chose chai")
        game.menu.append(.init(id: "mocha", name: "Mocha", price: 24))
        game.recipeBook?.practice["mocha"] = 20
        game.phase = .preparation
        XCTAssertNil(game.setSignature("mocha"))
        XCTAssertEqual(game.readerPreferences(1).first, "mocha")
    }

    func testOldSavesWithoutRecipeBookFieldsStillLoad() throws {
        var world = Neighborhood()
        world.locations[0].state.menu[1].name = "Grandma's bun"
        world.locations[0].state.menu[1].price = 17
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(world)) as? [String: Any])
        func strip(_ value: Any) -> Any {
            if var dictionary = value as? [String: Any] {
                for key in ["recipeBook", "tips", "pairings"] { dictionary[key] = nil }
                return dictionary.mapValues(strip)
            }
            if let array = value as? [Any] { return array.map(strip) }
            return value
        }
        object = strip(object) as! [String: Any]
        let restored = try JSONDecoder().decode(Neighborhood.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertNil(restored.activeGame.recipeBook)
        XCTAssertEqual(restored.activeGame.menu[1].name, "Grandma's bun")
        XCTAssertEqual(restored.activeGame.menu[1].price, 17)
        XCTAssertEqual(restored.activeGame.mastery(of: "bun"), .new)
        XCTAssertNil(restored.activeGame.todaysSpecial)
    }

    func testNeighbourhoodMasteryTakesEachRecipesBestCafe() {
        var world = Neighborhood()
        world.locations[0].state.recipeBook = RecipeBook(practice: ["latte": 60, "tea": 3])
        var garden = GameState()
        garden.recipeBook = RecipeBook(practice: ["tea": 130])
        world.locations.append(.init(id: "garden", state: garden))
        XCTAssertEqual(world.recipeMastery["latte"], .confident)
        XCTAssertEqual(world.recipeMastery["tea"], .mastered)
        XCTAssertNil(world.recipeMastery["quiche"])
    }

    func testTrayArtKnowsDrinksFromBites() {
        XCTAssertTrue(ServiceBatch(tick: 8, recipeID: "quiche", served: 1, missed: 0).pastry)
        XCTAssertFalse(ServiceBatch(tick: 8, recipeID: "iced-latte", served: 1, missed: 0).pastry)
        XCTAssertTrue(ServiceBatch(tick: 8, recipeID: "bun", served: 1, missed: 0).pastry)
        XCTAssertFalse(ServiceBatch(tick: 8, recipeID: nil, served: 0, missed: 1).pastry)
    }
}
