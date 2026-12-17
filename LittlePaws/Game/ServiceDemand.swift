import Foundation

enum Rush: String, CaseIterable, Codable, Sendable {
    case breakfast = "Breakfast", lunch = "Lunch", afternoon = "Afternoon"

    init(tick: Int) {
        self = tick < 100 ? .breakfast : tick < 200 ? .lunch : .afternoon
    }

    func peak(on day: Int) -> ClosedRange<Int> {
        switch self {
        case .breakfast: day == 1 ? 1...5 : 1...3
        case .lunch: day == 1 ? 14...15 : 14...16
        case .afternoon: day == 1 ? 26...27 : 26...28
        }
    }
}

enum Crowd: String, CaseIterable, Sendable {
    case commuters = "Commuters", neighbours = "Bakery fans", walkers = "Tea drinkers", readers = "Reader orders", patio = "Patio guests", visits = "Special visits"
}

extension Recipe {
    var audience: Crowd {
        if !isDrink { return .neighbours }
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
        // Opening morning starts with five pairs trying the menu together.
        let peak = period.peak(on: day)
        if peak.contains(wave) { return day == 1 ? 2 : 3 }
        let posted = report.notice == period && (1...6).contains(wave - peak.upperBound)
        let base = day > 1 && wave.isMultiple(of: 2) ? 2 : 1
        return base + (posted ? 1 : 0)
    }

    var customer: Crowd {
        let mix: (coffee: Int, bakery: Int) = switch Rush(tick: tick) {
        case .breakfast: (6, 2)
        case .lunch: (2, 6)
        case .afternoon: (2, 3)
        }
        // Stable rotation through twelve preferences. The site follows the
        // location ID even if the player renames or redecorates the café.
        let pick = (tick / 8 * 5 + day * 2) % 12
        if market == "garden", pick.isMultiple(of: 3) { return .walkers }
        if market == "bookshop", pick.isMultiple(of: 3) { return .commuters }
        if pick < mix.coffee { return .commuters }
        return pick < mix.coffee + mix.bakery ? .neighbours : .walkers
    }

    /// One order type per walk-in group, matching the tray shown in the scene.
    /// The opening pairs try the whole menu. Later groups favour local tastes,
    /// with extra turns for the daily special and signature from the recipe book.
    mutating func serve(usual: String?) -> MenuItem? {
        let choices = menu.filter(\.enabled).compactMap { item in
            Recipe.find(item.id).map { (item, $0) }
        }
        guard !choices.isEmpty else { return nil }
        let wave = tick / 8
        let rotation = orderRotation(choices.map { $0.0 })
        let turn = (wave + day) % rotation.count
        let favourites = choices.filter { $0.1.audience == customer }
        let standard: (MenuItem, Recipe)
        if (day == 1 && wave <= 5) || turn >= choices.count || favourites.isEmpty {
            guard let choice = choices.first(where: { $0.0.id == rotation[turn].id }) else { return nil }
            standard = choice
        } else {
            standard = favourites[(wave + day) % favourites.count]
        }
        let preferred = choices.first { item, recipe in
            item.id == usual && item.price <= recipe.fairLimit && available(recipe) > 0
        }
        let before = report
        var firstSale: MenuItem?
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
            let (item, recipe) = order == 0 ? preferred ?? standard : standard
            let crowd = order == 0 && preferred != nil ? recipe.audience : customer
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
                    if order == 0 { firstSale = item }
                    if (wave + order) % 2 == 1, let pair = pairingAddOn(for: recipe.id) {
                        sell(pair.item, recipe: pair.recipe, addOn: true)
                    }
                    continue
                }
                reason = .stock(Array(missing))
            }
            report.missed += 1
            report.service?.missed(item, reason: reason, at: tick)
        }
        stock.removeAll { $0.quantity <= 0 }
        // Named guests have their own portrait. Keep their receipt in the
        // totals so ServicePlan can exclude just that guest from the replay.
        let batch = ServiceBatch(tick: tick, recipeID: standard.0.id,
                                 served: report.served - before.served, missed: report.missed - before.missed,
                                 neighbourServed: usual == nil ? nil : firstSale != nil)
        serviceBatches = Array((serviceBatches ?? []).suffix(2)) + [batch]
        return firstSale
    }
}
