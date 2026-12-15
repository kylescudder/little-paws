import Foundation

struct ItemSales: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var sold = 0
    var revenue = 0
    var ingredients = 0
    var margin: Int { revenue - ingredients }
    var declined = 0
    var unavailable = 0
}

struct RushCount: Codable, Equatable, Sendable {
    var served = 0
    var missed = 0
    var visitors: Int { served + missed }
}

struct ServiceLedger: Codable, Equatable, Sendable {
    var periods: [String: RushCount] = [:]
    var crowds: [String: Int] = [:]
    var items: [String: ItemSales] = [:]
    var shortages: [String: Int] = [:]
    var short = 0
    var pricedOut = 0
    var busy = 0
    var full = 0
    var bestsellers: [ItemSales] {
        items.values.filter { $0.sold > 0 }.sorted { (-$0.sold, $0.id) < (-$1.sold, $1.id) }
    }

    mutating func sold(_ item: MenuItem, cost: Int, tip: Int, addOn: Bool, at tick: Int) {
        if !addOn { periods[Rush(tick: tick).rawValue, default: .init()].served += 1 }
        var line = items[item.id] ?? ItemSales(id: item.id, name: item.name)
        line.sold += 1
        line.revenue += item.price + tip
        line.ingredients += cost
        items[item.id] = line
    }

    enum Reason { case price, stock([String]), seats, team }

    mutating func missed(_ item: MenuItem, reason: Reason, at tick: Int) {
        periods[Rush(tick: tick).rawValue, default: .init()].missed += 1
        switch reason {
        case .price:
            pricedOut += 1
            items[item.id, default: .init(id: item.id, name: item.name)].declined += 1
        case .stock(let missing):
            short += 1
            items[item.id, default: .init(id: item.id, name: item.name)].unavailable += 1
            for id in missing { shortages[id, default: 0] += 1 }
        case .seats: full += 1
        case .team: busy += 1
        }
    }
}

extension Recipe {
    var fairLimit: Int { price + 4 }
    var localCost: Int {
        ingredients.reduce(0) { total, part in
            total + part.value * (Ingredient.all.first { $0.id == part.key }?.cost ?? 0)
        }
    }
}
