import Foundation

/// How well a café's cats know a recipe, earned one served portion at a time.
/// Long-term collections can read this through `GameState.mastery(of:)` or
/// `Neighborhood.recipeMastery`; the simulation owns how practice is earned.
enum RecipeMastery: Int, Comparable, CaseIterable, Sendable {
    case new, practised, confident, mastered
    /// Portions served (specials count double) needed for each level.
    static let thresholds = [0, 15, 50, 120]
    init(practice: Int) {
        self = Self.allCases.last { practice >= Self.thresholds[$0.rawValue] } ?? .new
    }
    var label: String {
        switch self {
        case .new: "Learning"
        case .practised: "Practised"
        case .confident: "Confident"
        case .mastered: "Mastered"
        }
    }
    var stars: Int { rawValue }
    /// A happy guest leaves one coin per star.
    var tip: Int { rawValue }
    var next: RecipeMastery? { Self(rawValue: rawValue + 1) }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// A drink and a bite that guests love together. Once a café has practised both,
/// a guest ordering one sometimes takes the other too.
struct RecipePairing: Identifiable, Sendable {
    let drink: String
    let food: String
    let name: String
    var id: String { "\(drink)+\(food)" }
    func includes(_ recipe: String) -> Bool { drink == recipe || food == recipe }
    func partner(of recipe: String) -> String { recipe == drink ? food : drink }
    static let all: [RecipePairing] = [
        .init(drink: "latte", food: "bun", name: "Morning paws"),
        .init(drink: "tea", food: "cake", name: "Garden party"),
        .init(drink: "cocoa", food: "cookie", name: "Moonlit nibble"),
        .init(drink: "iced-latte", food: "scone", name: "Sunny step"),
        .init(drink: "mint", food: "quiche", name: "Herb garden lunch"),
        .init(drink: "mocha", food: "brownie", name: "Midnight feast"),
        .init(drink: "iced-tea", food: "blossom", name: "Petal picnic"),
        .init(drink: "chai", food: "roll", name: "Fireside curl"),
        .init(drink: "cold-brew", food: "twist", name: "Cool and flaky"),
        .init(drink: "cooler", food: "toastie", name: "Summer lunchbox"),
        .init(drink: "apple-tea", food: "danish", name: "Orchard afternoon"),
        .init(drink: "spiced-latte", food: "gingerbread", name: "Winter window"),
        .init(drink: "latte", food: "egg-toast", name: "Sunrise table"),
        .init(drink: "mint", food: "cheesecake", name: "Cool and creamy"),
        .init(drink: "cocoa", food: "harvest", name: "Bonfire night"),
        .init(drink: "tea", food: "ploughman", name: "Orchard pause"),
        .init(drink: "iced-latte", food: "gateau", name: "Celebration slice"),
        .init(drink: "iced-tea", food: "souffle", name: "Golden hour")
    ]
    static func involving(_ recipe: String) -> [RecipePairing] { all.filter { $0.includes(recipe) } }
}

extension Recipe {
    /// Seasonal treats stay on the menu all year; in their season they are more often the special.
    static let seasons: [String: CafeSeason] = ["blossom": .spring, "cooler": .summer, "harvest": .autumn, "gingerbread": .winter]
    var season: CafeSeason? { Self.seasons[id] }
    /// Warm drinks are served in a mug; readers only order these.
    var isWarmDrink: Bool { shape == .mug }
    static func find(_ id: String) -> Recipe? { byID[id] }
}

/// A café's recipe progress. Missing in saves from before the recipe book, which read as an empty book.
struct RecipeBook: Codable, Equatable, Sendable {
    /// Practice per recipe ID: one per portion served, two for today's special.
    var practice: [String: Int] = [:]
    /// The player's chosen house dish. Guests ask for it more often and it builds goodwill.
    var signature: String?
    /// Ollie chalks a special up each morning from the recipes already discovered.
    var special: String?
    var specialDay: Int?
}

extension GameState {
    var book: RecipeBook { recipeBook ?? RecipeBook() }
    func isDiscovered(_ id: String) -> Bool { menu.contains { $0.id == id } }
    /// Discovered recipes in catalogue order. A recipe is discovered once it has a page on this café's menu.
    var discoveredRecipes: [Recipe] { Recipe.all.filter { isDiscovered($0.id) } }
    func practice(of id: String) -> Int { book.practice[id] ?? 0 }
    func mastery(of id: String) -> RecipeMastery { RecipeMastery(practice: practice(of: id)) }
    /// Today's special, or nil before the first morning or once the day it was chosen has passed.
    var todaysSpecial: String? { book.specialDay == day ? book.special.flatMap { isDiscovered($0) ? $0 : nil } : nil }
    var signatureDish: String? { book.signature.flatMap { isDiscovered($0) ? $0 : nil } }
    func isLearned(_ pairing: RecipePairing) -> Bool {
        mastery(of: pairing.drink) >= .practised && mastery(of: pairing.food) >= .practised
    }
    var learnedPairings: [RecipePairing] { RecipePairing.all.filter(isLearned) }

    /// Why a recipe is still waiting for its page.
    func discoveryHint(_ recipe: Recipe) -> String {
        if recipe.firstDay == 1 { return "Unlocks at level \(recipe.unlock) · \(recipe.goodwill) goodwill" }
        if day >= recipe.firstDay && reputation >= recipe.goodwill { return "Arrives on a coming morning" }
        if day >= recipe.firstDay { return "Needs \(recipe.goodwill) goodwill" }
        return "From day \(recipe.firstDay) · \(recipe.goodwill) goodwill"
    }

    /// Original recipes still join the menu by level, switched on. New pages arrive one per morning,
    /// in catalogue order, switched off so the player's menu only changes when they choose.
    mutating func discoverRecipes() {
        for recipe in Recipe.all where recipe.firstDay == 1 && reputation >= recipe.goodwill && !isDiscovered(recipe.id) {
            menu.append(.init(id: recipe.id, name: recipe.name, price: recipe.price))
            note("New recipe: \(recipe.name). A new reason to gather.")
        }
        if let recipe = Recipe.all.first(where: { $0.firstDay > 1 && !isDiscovered($0.id) && day >= $0.firstDay && reputation >= $0.goodwill }) {
            menu.append(.init(id: recipe.id, name: recipe.name, price: recipe.price, enabled: false))
            note("A new page for the recipe book: \(recipe.name). Add it to the menu whenever you like.")
        }
    }

    /// Picks a discovered recipe that still has something to teach. In-season treats are twice as likely.
    mutating func chooseSpecial(season: CafeSeason?) {
        let known = discoveredRecipes
        var pool = known.filter { mastery(of: $0.id) < .mastered }
        if pool.isEmpty { pool = known }
        if let season { pool += pool.filter { $0.season == season } }
        var book = self.book
        guard !pool.isEmpty else { book.special = nil; recipeBook = book; return }
        let pick = pool[(day * 7 + 3) % pool.count]
        book.special = pick.id
        book.specialDay = day
        recipeBook = book
        let name = menu.first { $0.id == pick.id }?.name ?? pick.name
        note("Today's special on the chalkboard: \(name).")
    }

    /// A signature dish must be one the cats have practised. Choosing or clearing it is free.
    mutating func setSignature(_ id: String?) -> String? {
        guard phase == .preparation else { return "Choose a signature dish before opening." }
        var book = self.book
        guard let id else {
            book.signature = nil
            recipeBook = book
            return nil
        }
        guard isDiscovered(id), let recipe = Recipe.find(id) else { return "Discover this recipe first." }
        guard mastery(of: id) >= .practised else {
            return "Serve \(recipe.name) \(RecipeMastery.thresholds[1]) times so the cats know it by heart."
        }
        book.signature = id
        recipeBook = book
        note("\(menu.first { $0.id == id }?.name ?? recipe.name) is our signature dish. Neighbours will come asking for it.")
        return nil
    }

    /// The enabled menu, with today's special and the signature dish each taking one extra turn.
    func orderRotation(_ enabled: [MenuItem]) -> [MenuItem] {
        var rotation = enabled
        for id in [todaysSpecial, signatureDish].compactMap({ $0 }) {
            if let item = enabled.first(where: { $0.id == id }) { rotation.append(item) }
        }
        return rotation
    }

    /// Records one portion and returns the tip it earns from the café's mastery before this portion.
    mutating func practise(_ id: String) -> Int {
        let tip = mastery(of: id).tip
        var book = self.book
        book.practice[id, default: 0] += todaysSpecial == id ? 2 : 1
        recipeBook = book
        return tip
    }

    /// The other half of a learned pairing that is on the menu, in stock and fairly priced.
    func pairingAddOn(for id: String) -> (item: MenuItem, recipe: Recipe)? {
        for pairing in RecipePairing.involving(id) where isLearned(pairing) {
            let partner = pairing.partner(of: id)
            guard let item = menu.first(where: { $0.id == partner && $0.enabled }), let recipe = Recipe.find(partner),
                  available(recipe) > 0, item.price <= recipe.price + 4 else { continue }
            return (item, recipe)
        }
        return nil
    }

    /// Readers favour the café's signature if it is warm, then cocoa, latte and tea in turn,
    /// then any other warm drink the café has discovered.
    func readerPreferences(_ index: Int) -> [String] {
        let classics = ["cocoa", "latte", "tea"]
        var order = classics.indices.map { classics[(index + $0) % classics.count] }
        order += discoveredRecipes.filter { $0.isWarmDrink && !classics.contains($0.id) }.map(\.id)
        if let signature = signatureDish, Recipe.find(signature)?.isWarmDrink == true {
            order.removeAll { $0 == signature }
            order.insert(signature, at: 0)
        }
        return order
    }

    /// Ingredients worth showing in the pantry: the six staples, anything a discovered recipe
    /// needs, and anything already on the shelves or on its way.
    var pantryIngredients: [Ingredient] {
        let needed = Set(discoveredRecipes.flatMap(\.ingredients.keys))
        let held = Set(stock.map(\.ingredient) + deliveries.map(\.ingredient))
        return Ingredient.all.filter { ingredient in
            Ingredient.staples.contains { $0.id == ingredient.id } || needed.contains(ingredient.id) || held.contains(ingredient.id)
        }
    }
}

extension Neighborhood {
    /// The best mastery of each recipe across every café, for collections and milestones.
    var recipeMastery: [String: RecipeMastery] {
        var best: [String: RecipeMastery] = [:]
        for location in locations {
            for recipe in location.state.discoveredRecipes {
                best[recipe.id] = max(best[recipe.id] ?? .new, location.state.mastery(of: recipe.id))
            }
        }
        return best
    }
}

/// The evening report's line about practised recipes and pairings.
struct RecipeReportNote {
    let report: DayReport
    var text: String? {
        let tips = report.tips ?? 0, pairs = report.pairings ?? 0
        switch (tips > 0, pairs > 0) {
        case (true, true): return "Practised recipes earned \(tips) coins in tips · \(pairs) perfect pairings"
        case (true, false): return "Practised recipes earned \(tips) coins in tips"
        case (false, true): return "\(pairs) perfect pairings ordered together"
        default: return nil
        }
    }
}

#if DEBUG
/// A tenth-morning café for UI journeys: eight new pages, some practice and an autumn special.
@MainActor enum RecipeBookFixture {
    static func apply(to store: GameStore) {
        var game = store.game
        game.reputation = 200
        for _ in 0..<9 {
            game.phase = .review
            game.nextDay(season: .autumn)
        }
        var book = game.book
        book.practice = ["latte": 64, "bun": 40, "tea": 130, "cake": 16, "cocoa": 15, "cookie": 8, "iced-latte": 3]
        book.special = "quiche"
        book.specialDay = game.day
        game.recipeBook = book
        // The starting stock has long been composted; fill the shelves as a player would.
        game.stock = Ingredient.all.map { StockBatch(ingredient: $0.id, quantity: 12, expires: game.day + 3, quality: 1) }
        store.game = game
        store.save()
    }
}
#endif
