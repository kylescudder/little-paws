import Foundation

struct ServiceForecast: Sendable {
    var report: DayReport
    var basket: [String: Int] = [:]
    var cost = 0
    var limited = false
    var needs: [String: Int] = [:]
}

extension GameState {
    // An inexpensive reminder in the morning HUD. Shared ingredients make
    // this an upper bound, so use the full forecast for purchasing.
    var lowStock: Bool {
        guard phase == .preparation else { return false }
        let enabled = Set(menu.filter(\.enabled).map(\.id))
        return !enabled.isEmpty && Recipe.all.filter { enabled.contains($0.id) }.reduce(0) { $0 + available($1) } < 15
    }

    private mutating func previewShift(booking: CelebrationBooking?) {
        guard let market else {
            advance(Self.dayLength)
            return
        }
        var location = CafeLocation(id: market, state: self, operating: true, booking: booking)
        for tick in 1...Self.dayLength {
            location.serveNeighbours(at: tick, state: &self)
            location.celebrate(in: &self)
        }
    }

    /// Replay service on value copies. A second run with full shelves tells us
    /// what the current menu and shift can actually sell, including readers.
    func forecast(budget: Int? = nil, booking: CelebrationBooking? = nil) -> ServiceForecast {
        guard phase == .preparation, staff.contains(where: { !$0.resting }),
              menu.contains(where: \.enabled) else { return ServiceForecast(report: report) }
        var preview = self
        preview.phase = .service
        preview.report.service = ServiceLedger()
        var supplied = preview
        preview.previewShift(booking: booking)
        var result = ServiceForecast(report: preview.report)
        supplied.stock = Ingredient.all.map {
            StockBatch(ingredient: $0.id, quantity: 1000, expires: day + 1, quality: 1)
        }
        supplied.previewShift(booking: booking)

        // Reserve complete recipes only. Tomorrow's deliveries occupy space
        // today but cannot cover any of today's ingredient requirements.
        var remaining = Dictionary(uniqueKeysWithValues: Ingredient.all.map { ($0.id, quantity($0.id)) })
        let spendingLimit = min(coins, budget ?? coins)
        var room = capacity - stored - pending
        for line in supplied.report.service?.bestsellers ?? [] {
            guard let recipe = Recipe.all.first(where: { $0.id == line.id }) else { continue }
            for (id, amount) in recipe.ingredients { result.needs[id, default: 0] += amount * line.sold }
            for _ in 0..<line.sold {
                var extra: [String: Int] = [:]
                var price = 0
                for (id, amount) in recipe.ingredients {
                    let missing = amount - remaining[id, default: 0]
                    if missing > 0, let ingredient = Ingredient.all.first(where: { $0.id == id }) {
                        extra[id] = missing
                        price += ingredient.cost * missing
                    }
                }
                let space = extra.values.reduce(0, +)
                guard space <= room, result.cost + price <= spendingLimit else {
                    result.limited = true
                    break
                }
                room -= space
                result.cost += price
                for (id, amount) in extra { result.basket[id, default: 0] += amount }
                for (id, amount) in recipe.ingredients {
                    remaining[id] = max(0, remaining[id, default: 0] - amount)
                }
            }
        }
        return result
    }

    mutating func fillPantry(budget: Int? = nil, booking: CelebrationBooking? = nil) -> String? {
        guard phase == .preparation else { return "Restock before opening." }
        let plan = forecast(budget: budget, booking: booking)
        guard !plan.basket.isEmpty else { return "No complete orders to add. Check your menu, space and purse." }
        var updated = self
        for (id, count) in plan.basket.sorted(by: { $0.key < $1.key }) {
            if let problem = updated.order(id, quantity: count, artisan: false) { return problem }
        }
        self = updated
        return nil
    }
}
