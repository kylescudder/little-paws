import Foundation

enum Appliance: String, CaseIterable, Codable, Sendable {
    case espresso, oven, fridge
    var title: String {
        switch self {
        case .espresso: "Twin espresso machine"
        case .oven: "Double oven"
        case .fridge: "Walk-in fridge"
        }
    }
    var price: Int {
        switch self {
        case .espresso: 210
        case .oven: 230
        case .fridge: 270
        }
    }
    var benefit: String {
        switch self {
        case .espresso: "One extra coffee order per group when seats allow."
        case .oven: "One extra bake per group when seats allow."
        case .fridge: "60 more spaces. New short-life batches keep an extra day."
        }
    }
}

enum Craft: String, CaseIterable, Sendable {
    case drinks = "Drinks", baking = "Baking", care = "Care"
    func lesson(_ rank: Int) -> String {
        switch self {
        case .drinks: rank == 1 ? "+1 goodwill per drink" : "One extra drink per group"
        case .baking: rank == 1 ? "+1 goodwill per bake" : "One extra bake per group"
        case .care: rank == 1 ? "Save 10 energy per shift" : "All on shift save 10 energy"
        }
    }
}

extension CatStaff {
    var lessonPoints: Int { max(0, skill - 1 - (lessons ?? [:]).values.reduce(0, +)) }
    func rank(_ craft: Craft) -> Int { lessons?[craft.rawValue] ?? 0 }
}

extension Recipe {
    var craft: Craft { ingredients["flour"] == nil ? .drinks : .baking }
}

extension GameState {
    func shelfLife(_ ingredient: Ingredient) -> Int {
        ingredient.shelfLife + (equipment?.contains(.fridge) == true && ingredient.shelfLife <= 2 ? 1 : 0)
    }

    mutating func upgrade(_ appliance: Appliance) -> String? {
        guard phase == .preparation else { return "Fit equipment before opening." }
        guard equipment?.contains(appliance) != true else { return "Already fitted here." }
        guard coins >= appliance.price else { return "Save \(appliance.price) coins for this upgrade." }
        coins -= appliance.price
        report.investments += appliance.price
        equipment = (equipment ?? []).union([appliance])
        return nil
    }

    mutating func specialise(_ id: String, in craft: Craft) -> String? {
        guard phase == .preparation, let i = staff.firstIndex(where: { $0.id == id }) else {
            return "Choose a cat here before opening."
        }
        let cat = staff[i]
        guard cat.rank(craft) < 2 else { return "Both lessons learned." }
        guard cat.lessonPoints > 0 else { return "Train first to earn a lesson." }
        var lessons = cat.lessons ?? [:]
        lessons[craft.rawValue, default: 0] += 1
        staff[i].lessons = lessons
        return nil
    }
}
