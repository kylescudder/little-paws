import Foundation

struct Ingredient: Identifiable, Codable, Sendable {
    var id: String
    var name: String
    var cost: Int
    var shelfLife: Int
    static let all: [Ingredient] = [
        .init(id: "beans", name: "Coffee beans", cost: 3, shelfLife: 5),
        .init(id: "milk", name: "Oat milk", cost: 2, shelfLife: 2),
        .init(id: "flour", name: "Flour", cost: 2, shelfLife: 6),
        .init(id: "berries", name: "Strawberries", cost: 3, shelfLife: 2),
        .init(id: "tea", name: "Tea leaves", cost: 2, shelfLife: 6),
        .init(id: "cocoa", name: "Cocoa", cost: 3, shelfLife: 5)
    ]
}
struct Recipe: Identifiable, Codable, Sendable {
    var id: String
    var name: String
    var subtitle: String
    var ingredients: [String: Int]
    var price: Int
    var unlock: Int
    static let all: [Recipe] = [
        .init(id: "latte", name: "Cloud latte", subtitle: "A little cup of comfort", ingredients: ["beans": 1, "milk": 1], price: 14, unlock: 1),
        .init(id: "bun", name: "Pawprint bun", subtitle: "Fresh from the tiny oven", ingredients: ["flour": 2, "milk": 1], price: 15, unlock: 1),
        .init(id: "tea", name: "Garden tea", subtitle: "Steeped slowly, served kindly", ingredients: ["tea": 1], price: 9, unlock: 1),
        .init(id: "cake", name: "Strawberry cloud", subtitle: "A very berry slice", ingredients: ["flour": 1, "berries": 2, "milk": 1], price: 23, unlock: 2),
        .init(id: "cocoa", name: "Sleepy cocoa", subtitle: "For rainy little afternoons", ingredients: ["cocoa": 1, "milk": 1], price: 15, unlock: 3),
        .init(id: "cookie", name: "Moon cookie", subtitle: "Crumbs worth staying for", ingredients: ["flour": 1, "cocoa": 1], price: 13, unlock: 4)
    ]
}
enum DecorCategory: String, CaseIterable, Codable, Sendable {
    case shelves = "Shelves", tables = "Tables", chairs = "Chairs", lamps = "Lamps", plants = "Plants", art = "Wall art", counters = "Counters", rugs = "Rugs", boards = "Menu boards"
}
struct Furniture: Identifiable, Sendable {
    var id: String
    var name: String
    var category: DecorCategory
    var color: String
    var price: Int
    var seats: Int = 0
    static let all: [Furniture] = {
        var items: [Furniture] = []
        let groups: [(DecorCategory, [(String, String)])] = [
            (.shelves, [("Story nook", "AE7D4D"), ("Open oak", "C59A5E"), ("Tiny library", "826652"), ("Sage cubbies", "90A07F"), ("Record shelf", "9D7C6B")]),
            (.tables, [("Honey oak", "B97A42"), ("Picnic", "AA6352"), ("Sage bistro", "93966B"), ("Pink terrazzo", "D99F9A"), ("Walnut", "775345"), ("Cloud white", "E9DCC0")]),
            (.chairs, [("Spindle", "B47C50"), ("Velvet", "B78591"), ("Mint stool", "8BAC96"), ("Wicker", "CDAE71"), ("Mushroom", "C87860")]),
            (.lamps, [("Mushroom", "D27B49"), ("Paper lantern", "E9CE8C"), ("Library", "77936E"), ("Tulip", "C795AF"), ("Amber globe", "DAAB59"), ("Star", "E8CF87")]),
            (.plants, [("Monstera", "718456"), ("Little fern", "87A66F"), ("Olive tree", "7A8B64"), ("Wildflowers", "C58D9C"), ("Trailing ivy", "728C64"), ("Cactus", "89A279")]),
            (.art, [("Sleepy cat", "B98461"), ("Botanical", "89976A"), ("Moonrise", "B69BAD"), ("Tiny seaside", "8AAFB1"), ("Croissant club", "CFA06B"), ("Gallery trio", "AA725A")]),
            (.counters, [("Oak bakery", "BE8A5C"), ("Sage kitchen", "91A286"), ("Rose tile", "C28E87"), ("Walnut bar", "7E5B4D")]),
            (.rugs, [("Patchwork", "B88474"), ("Meadow", "9CA67D"), ("Strawberry", "CD8C8B"), ("Woven oat", "CCB184"), ("Night garden", "9095AB")]),
            (.boards, [("Train board", "48574D"), ("Brown paper", "BD9164"), ("Chalkboard", "586653"), ("Letter board", "BB9C7B")])
        ]
        for (category, variants) in groups {
            for (index, variant) in variants.enumerated() {
                items.append(.init(id: "\(category.rawValue)-\(index)", name: variant.0, category: category, color: variant.1, price: category == .tables ? 65 : category == .counters ? 100 : 25 + index * 7, seats: category == .tables ? 2 : 0))
            }
        }
        return items
    }()
    static func find(_ id: String) -> Furniture { all.first { $0.id == id } ?? all[0] }
    /// Deep, soft chairs a reader will happily sink into for an afternoon.
    var isComfy: Bool { category == .chairs && ["Velvet", "Wicker", "Mushroom"].contains(name) }
}
struct FloorStyle: Identifiable, Sendable {
    var id: String
    var name: String
    var light: String
    var dark: String
    static let all: [FloorStyle] = [
        .init(id: "oak", name: "Honey oak", light: "D5A05E", dark: "C28A4F"),
        .init(id: "checker", name: "Sage checker", light: "EBDDCA", dark: "ACA67F"),
        .init(id: "rose", name: "Rose tile", light: "E8C6B7", dark: "CCAA9C"),
        .init(id: "walnut", name: "Walnut", light: "A48065", dark: "94735D"),
        .init(id: "butter", name: "Buttercream", light: "EFE1B9", dark: "DACA9F"),
        .init(id: "blue", name: "Blue quilt", light: "CBD4CC", dark: "A1B5BA")
    ]
}
