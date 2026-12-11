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
