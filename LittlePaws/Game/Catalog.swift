import Foundation

struct Ingredient: Identifiable, Codable, Sendable {
    var id: String
    var name: String
    var cost: Int
    var shelfLife: Int
    static let staples: [Ingredient] = [
        .init(id: "beans", name: "Coffee beans", cost: 3, shelfLife: 5),
        .init(id: "milk", name: "Oat milk", cost: 2, shelfLife: 2),
        .init(id: "flour", name: "Flour", cost: 2, shelfLife: 6),
        .init(id: "berries", name: "Strawberries", cost: 3, shelfLife: 2),
        .init(id: "tea", name: "Tea leaves", cost: 2, shelfLife: 6),
        .init(id: "cocoa", name: "Cocoa", cost: 3, shelfLife: 5)
    ]
    static let all = staples + [
        Ingredient(id: "eggs", name: "Free-range eggs", cost: 3, shelfLife: 3),
        Ingredient(id: "cheese", name: "Mild cheese", cost: 4, shelfLife: 4),
        Ingredient(id: "herbs", name: "Fresh herbs", cost: 2, shelfLife: 2),
        Ingredient(id: "spice", name: "Baking spices", cost: 2, shelfLife: 7),
        Ingredient(id: "apple", name: "Orchard apples", cost: 3, shelfLife: 4)
    ]
}

enum RecipeChapter: String, Codable, CaseIterable, Sendable {
    case coffee = "Coffee & cocoa", tea = "Teas", pastry = "Pastries"
    case dessert = "Desserts", lunch = "Lunch", seasonal = "Seasonal"
}

enum RecipeShape: String, Codable, Sendable {
    case mug, glass, roll, slice, cookie, tart, toast, gingerbread
}

struct Recipe: Identifiable, Codable, Sendable {
    var id: String
    var name: String
    var subtitle: String
    var ingredients: [String: Int]
    var price: Int
    var unlock: Int
    var chapter: RecipeChapter
    var shape: RecipeShape
    var tint: String
    var firstDay = 1
    var goodwill: Int { max((unlock - 1) * 12, (firstDay - 2) * 10) }
    var isDrink: Bool { shape == .mug || shape == .glass }
    static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    static let all: [Recipe] = [
        .init(id: "latte", name: "Cloud latte", subtitle: "A little cup of comfort", ingredients: ["beans": 1, "milk": 1], price: 14, unlock: 1, chapter: .coffee, shape: .mug, tint: "D79A68"),
        .init(id: "bun", name: "Pawprint bun", subtitle: "Fresh from the tiny oven", ingredients: ["flour": 2, "milk": 1], price: 15, unlock: 1, chapter: .pastry, shape: .roll, tint: "E7A352"),
        .init(id: "tea", name: "Garden tea", subtitle: "Steeped slowly, served kindly", ingredients: ["tea": 1], price: 9, unlock: 1, chapter: .tea, shape: .mug, tint: "9BAD64"),
        .init(id: "cake", name: "Strawberry cloud", subtitle: "A very berry slice", ingredients: ["flour": 1, "berries": 2, "milk": 1], price: 23, unlock: 2, chapter: .dessert, shape: .slice, tint: "ED9291"),
        .init(id: "cocoa", name: "Sleepy cocoa", subtitle: "For rainy little afternoons", ingredients: ["cocoa": 1, "milk": 1], price: 15, unlock: 3, chapter: .coffee, shape: .mug, tint: "94543A"),
        .init(id: "cookie", name: "Moon cookie", subtitle: "Crumbs worth staying for", ingredients: ["flour": 1, "cocoa": 1], price: 13, unlock: 4, chapter: .dessert, shape: .cookie, tint: "AE6946"),
        .init(id: "iced-latte", name: "Iced latte", subtitle: "A swirl of milk over coffee ice", ingredients: ["beans": 2, "milk": 1], price: 18, unlock: 2, chapter: .coffee, shape: .glass, tint: "B57952", firstDay: 3),
        .init(id: "scone", name: "Berry scone", subtitle: "Split warm with strawberry jam", ingredients: ["flour": 2, "berries": 1], price: 17, unlock: 2, chapter: .pastry, shape: .roll, tint: "CF6A61", firstDay: 4),
        .init(id: "toastie", name: "Cheese toastie", subtitle: "Golden edges and a gooey middle", ingredients: ["flour": 1, "cheese": 1], price: 17, unlock: 3, chapter: .lunch, shape: .toast, tint: "FFB744", firstDay: 5),
        .init(id: "mint", name: "Meadow mint", subtitle: "Green tea with a sprig of mint", ingredients: ["tea": 1, "herbs": 1], price: 14, unlock: 3, chapter: .tea, shape: .mug, tint: "5A9D83", firstDay: 6),
        .init(id: "blossom", name: "Blossom tart", subtitle: "Spring petals of sliced strawberry", ingredients: ["berries": 2, "flour": 1, "eggs": 1], price: 24, unlock: 4, chapter: .seasonal, shape: .tart, tint: "EC818E", firstDay: 7),
        .init(id: "mocha", name: "Midnight mocha", subtitle: "Dark chocolate and a double shot", ingredients: ["beans": 2, "milk": 1, "cocoa": 1], price: 24, unlock: 4, chapter: .coffee, shape: .mug, tint: "734647", firstDay: 8),
        .init(id: "quiche", name: "Garden quiche", subtitle: "Chives tucked into a cheesy custard", ingredients: ["flour": 1, "eggs": 1, "cheese": 1, "herbs": 1], price: 26, unlock: 4, chapter: .lunch, shape: .tart, tint: "96AB52", firstDay: 9),
        .init(id: "iced-tea", name: "Iced berry tea", subtitle: "Cold steep with muddled berries", ingredients: ["tea": 1, "berries": 1], price: 16, unlock: 4, chapter: .tea, shape: .glass, tint: "DA6468", firstDay: 10),
        .init(id: "roll", name: "Cinnamon curl", subtitle: "Spiced spirals with oat glaze", ingredients: ["flour": 2, "milk": 1, "spice": 1], price: 21, unlock: 5, chapter: .pastry, shape: .roll, tint: "B26132", firstDay: 11),
        .init(id: "brownie", name: "Fudge brownie", subtitle: "A soft centre and a crackly top", ingredients: ["cocoa": 2, "flour": 1, "eggs": 1], price: 25, unlock: 5, chapter: .dessert, shape: .slice, tint: "915344", firstDay: 12),
        .init(id: "cooler", name: "Summer cooler", subtitle: "Apple ice, mint and strawberry juice", ingredients: ["apple": 1, "herbs": 1, "berries": 1], price: 21, unlock: 5, chapter: .seasonal, shape: .glass, tint: "F08754", firstDay: 13),
        .init(id: "egg-toast", name: "Sunrise toast", subtitle: "Soft eggs on herby sourdough", ingredients: ["flour": 1, "eggs": 2, "herbs": 1], price: 24, unlock: 5, chapter: .lunch, shape: .toast, tint: "FFF1B4", firstDay: 14),
        .init(id: "chai", name: "Cosy chai", subtitle: "Oat milk, cardamom and clove", ingredients: ["tea": 1, "milk": 1, "spice": 1], price: 19, unlock: 5, chapter: .tea, shape: .mug, tint: "DE8850", firstDay: 15),
        .init(id: "danish", name: "Orchard Danish", subtitle: "Folds of pastry and apple custard", ingredients: ["apple": 1, "flour": 2, "eggs": 1], price: 24, unlock: 5, chapter: .pastry, shape: .tart, tint: "E2AC50", firstDay: 16),
        .init(id: "cold-brew", name: "Cocoa cold brew", subtitle: "Slow coffee over chocolate ice", ingredients: ["beans": 2, "cocoa": 1], price: 23, unlock: 5, chapter: .coffee, shape: .glass, tint: "794531", firstDay: 17),
        .init(id: "cheesecake", name: "Velvet cheesecake", subtitle: "Fresh cheese and a cocoa crust", ingredients: ["cheese": 2, "eggs": 1, "cocoa": 1], price: 30, unlock: 5, chapter: .dessert, shape: .slice, tint: "FFE2A1", firstDay: 18),
        .init(id: "harvest", name: "Harvest pie", subtitle: "An autumn lattice of spiced apples", ingredients: ["apple": 2, "flour": 2, "spice": 1], price: 29, unlock: 5, chapter: .seasonal, shape: .tart, tint: "BE6234", firstDay: 19),
        .init(id: "ploughman", name: "Orchard melt", subtitle: "Sharp apple, soft cheese and thyme", ingredients: ["cheese": 1, "apple": 1, "herbs": 1, "flour": 1], price: 27, unlock: 5, chapter: .lunch, shape: .toast, tint: "AFBE58", firstDay: 20),
        .init(id: "apple-tea", name: "Iced apple tea", subtitle: "Crisp apple with a cinnamon stick", ingredients: ["apple": 1, "tea": 2, "spice": 1], price: 23, unlock: 5, chapter: .tea, shape: .glass, tint: "DCA443", firstDay: 21),
        .init(id: "twist", name: "Chocolate twist", subtitle: "Cocoa ribbon in flaky pastry", ingredients: ["flour": 2, "eggs": 1, "cocoa": 2], price: 29, unlock: 5, chapter: .pastry, shape: .roll, tint: "75443C", firstDay: 22),
        .init(id: "spiced-latte", name: "Fireside latte", subtitle: "A double shot with ginger foam", ingredients: ["beans": 2, "milk": 1, "spice": 1], price: 25, unlock: 5, chapter: .coffee, shape: .mug, tint: "BE603A", firstDay: 23),
        .init(id: "gateau", name: "Bramble gâteau", subtitle: "Chocolate sponge and berry cream", ingredients: ["berries": 2, "cocoa": 1, "flour": 1, "milk": 1], price: 32, unlock: 5, chapter: .dessert, shape: .slice, tint: "AD4761", firstDay: 24),
        .init(id: "souffle", name: "Cheese soufflé", subtitle: "A little hill of golden cheese", ingredients: ["eggs": 2, "cheese": 2, "milk": 1], price: 35, unlock: 5, chapter: .lunch, shape: .roll, tint: "FFCA6B", firstDay: 25),
        .init(id: "gingerbread", name: "Gingerbread cat", subtitle: "A winter biscuit with iced whiskers", ingredients: ["flour": 2, "spice": 2, "eggs": 1], price: 30, unlock: 5, chapter: .seasonal, shape: .gingerbread, tint: "C16C39", firstDay: 26)
    ]
}
