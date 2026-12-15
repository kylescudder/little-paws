import Foundation

enum Rush: String, CaseIterable, Codable, Sendable {
    case breakfast = "Breakfast", lunch = "Lunch", afternoon = "Afternoon"

    init(tick: Int) {
        self = tick < 100 ? .breakfast : tick < 200 ? .lunch : .afternoon
    }

    var peak: ClosedRange<Int> {
        switch self {
        case .breakfast: 1...3
        case .lunch: 14...16
        case .afternoon: 26...28
        }
    }
}

enum Crowd: String, CaseIterable, Sendable {
    case commuters = "Commuters", neighbours = "Bakery fans", walkers = "Tea drinkers", readers = "Reader orders"
}

extension Recipe {
    var audience: Crowd {
        if ingredients["flour"] != nil { return .neighbours }
        if ingredients["tea"] != nil { return .walkers }
        return .commuters
    }
}

extension GameState {
    /// A quiet opening day. Once word gets out each rush brings an extra guest
    /// per group, independently of how many orders the team can fulfil.
    var waveSize: Int {
        let wave = tick / 8
        let period = Rush(tick: tick)
        if period.peak.contains(wave) { return day == 1 ? 2 : 3 }
        let posted = report.notice == period && (1...6).contains(wave - period.peak.upperBound)
        let base = day > 1 && wave.isMultiple(of: 2) ? 2 : 1
        return base + (posted ? 1 : 0)
    }

    func customer(_ order: Int) -> Crowd {
        let mix: (coffee: Int, bakery: Int) = switch Rush(tick: tick) {
        case .breakfast: (6, 2)
        case .lunch: (2, 6)
        case .afternoon: (2, 3)
        }
        // Stable rotation through twelve preferences. The site follows the
        // location ID even if the player renames or redecorates the café.
        let pick = (tick / 8 * 5 + order * 7 + day * 3) % 12
        if market == "garden", pick.isMultiple(of: 3) { return .walkers }
        if market == "bookshop", pick.isMultiple(of: 3) { return .commuters }
        if pick < mix.coffee { return .commuters }
        return pick < mix.coffee + mix.bakery ? .neighbours : .walkers
    }

    mutating func serve() {
        let choices = menu.filter(\.enabled).compactMap { item in
            Recipe.all.first(where: { $0.id == item.id }).map { (item, $0) }
        }
        guard !choices.isEmpty else { return }
        let working = staff.filter { !$0.resting }
        let skill = working.reduce(0) { $0 + $1.skill }
        let tired = working.filter { $0.energy < 50 }.count
        let team = working.isEmpty ? 0 : max(1, working.count + skill / 4 - tired)
        let tables = seats / 2
        var helpers = working.flatMap { cat in
            Craft.allCases.filter { $0 != .care && cat.rank($0) == 2 }
        }
        var oven = equipment?.contains(.oven) == true
        var espresso = equipment?.contains(.espresso) == true
        var regular = 0
        var accepted = 0
        for order in 0..<waveSize {
            let crowd = customer(order)
            let favourites = choices.filter { $0.1.audience == crowd }
            let options = favourites.isEmpty ? choices : favourites
            let (item, recipe) = options[(tick / 8 + day + order) % options.count]
            report.service?.crowds[crowd.rawValue, default: 0] += 1
            let reason: ServiceLedger.Reason
            let extra = max(0, item.price - recipe.fairLimit)
            let resistance = (tick / 8 * 7 + day + order * 3) % 10
            if extra > 0 && resistance < min(10, 3 + extra / 2) {
                reason = .price
            } else if accepted >= tables {
                reason = .seats
            } else {
                // Use specialised slots first, keeping general capacity for mixed groups.
                if oven && recipe.craft == .baking { oven = false }
                else if espresso && recipe.ingredients["beans"] != nil { espresso = false }
                else if let index = helpers.firstIndex(of: recipe.craft) { helpers.remove(at: index) }
                else if regular < team { regular += 1 }
                else {
                    report.missed += 1
                    report.service?.missed(item, reason: .team, at: tick)
                    continue
                }
                // A guest has a place in this group even if their order sells out.
                accepted += 1
                let missing = recipe.ingredients.filter { quantity($0.key) < $0.value }.keys
                if missing.isEmpty {
                    sell(item, recipe: recipe)
                    continue
                }
                reason = .stock(Array(missing))
            }
            report.missed += 1
            report.service?.missed(item, reason: reason, at: tick)
        }
        stock.removeAll { $0.quantity <= 0 }
    }
}
