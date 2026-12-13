import Foundation

enum DayPhase: String, Codable, Sendable { case preparation, service, review }
struct StockBatch: Identifiable, Codable, Sendable {
    var id = UUID().uuidString
    var ingredient: String
    var quantity: Int
    var expires: Int
    var quality: Int
}
struct Delivery: Identifiable, Codable, Sendable {
    var id = UUID().uuidString
    var ingredient: String
    var quantity: Int
    var arrival: Int
    var quality: Int
}
struct MenuItem: Identifiable, Codable, Sendable {
    var id: String
    var name: String
    var price: Int
    var enabled = true
}
struct PlacedFurniture: Identifiable, Codable, Sendable {
    var id = UUID().uuidString
    var furnitureID: String
    var column: Int
    var row: Int
    var rotated = false
    /// The chosen style and colourway. Missing in saves from before customisable pieces.
    var style: String?
    var palette: String?
    init(furnitureID: String, column: Int, row: Int, look: FurnitureLook? = nil) {
        self.furnitureID = furnitureID
        self.column = column
        self.row = row
        style = look?.style
        palette = look?.palette
    }
    var item: Furniture { Furniture.find(furnitureID) }
    var look: FurnitureLook {
        if style == nil, palette == nil, let legacy = LegacyDecor.furniture[furnitureID] { return .init(style: legacy.style, palette: legacy.palette) }
        return item.validLook(style: style, palette: palette)
    }
}
struct DayReport: Codable, Sendable {
    var day: Int
    var revenue = 0
    var served = 0
    var missed = 0
    var wages = 0
    var upkeep = 0
    var supplies = 0
    var waste = 0
    var investments = 0
    var grant = 0
    /// Mastery tips, already included in revenue. Missing in older saves.
    var tips: Int?
    /// Paired drinks and bites added to a guest's order, already included in revenue.
    var pairings: Int?
    /// Receipts for optional furniture visits, already included in served and revenue.
    var requestServed: String?
    var pastrySold: String?
    var profit: Int { revenue - wages - upkeep - supplies - investments }
}
struct GameEvent: Codable, Sendable {
    var title: String
    var body: String
    var action: String
    var resolution: String? = nil
    var neighbourID: String?
}
struct GameState: Codable, Sendable {
    static let dayLength = 300
    var version = 1
    var cafeName = "Little Paws"
    var signColor = "7F9275"
    var day = 1
    var phase: DayPhase = .preparation
    var tick = 0
    var coins = 900
    var reputation = 0
    var floorID = "planks.honey"
    var wallpaper = "pinstripe.buttermilk"
    var staff = Array(CatStaff.candidates.prefix(2))
    var menu = Recipe.all.filter { $0.unlock == 1 }.map { MenuItem(id: $0.id, name: $0.name, price: $0.price) }
    var stock = Ingredient.staples.map { StockBatch(ingredient: $0.id, quantity: 14, expires: $0.shelfLife + 1, quality: 1) }
    var deliveries: [Delivery] = []
    var furniture: [PlacedFurniture] = [
        .init(furnitureID: "wood-table", column: 2, row: 2, look: .init(style: "bistro", palette: "honey")),
        .init(furnitureID: "wood-table", column: 5, row: 2, look: .init(style: "bistro", palette: "sage")),
        .init(furnitureID: "wood-table", column: 2, row: 4, look: .init(style: "bistro", palette: "honey")),
        .init(furnitureID: "stone-table", column: 5, row: 4, look: .init(style: "terrazzo", palette: "pink")),
        .init(furnitureID: "floor-lamp", column: 8, row: 2, look: .init(style: "mushroom", palette: "terracotta")),
        .init(furnitureID: "plant-large", column: 8, row: 4, look: .init(style: "monstera", palette: "terracotta")),
        .init(furnitureID: "framed-print", column: 0, row: 0, look: .init(style: "cat", palette: "walnut")),
        .init(furnitureID: "menu-board", column: 3, row: 0, look: .init(style: "train", palette: "walnut"))
    ]
    /// 2×2 squares bought beyond the original room, in the order they were bought.
    /// Missing in saves from before expansion.
    var extraPlots: [RoomPlot]?
    var plots: Set<RoomPlot> { CafeRoom.original.union(extraPlots ?? []) }
    var expansionCount: Int { extraPlots?.count ?? 0 }
    func contains(column: Int, row: Int) -> Bool { plots.contains(.containing(column: column, row: row)) }
    /// A tile with no café above it carries the back wall; only wall pieces hang there.
    func isWallTile(column: Int, row: Int) -> Bool { contains(column: column, row: row) && !contains(column: column, row: row - 1) }
    /// The aisle behind the counter and the one by the door stay clear for the cats.
    func isWalkway(_ row: Int) -> Bool { CafeRoom.walkways.contains(row) }
    var buyablePlots: [RoomPlot] { CafeRoom.lot.filter { CafeRoom.problem(buying: $0, owned: plots) == nil } }
    /// The price of the next square, or nil once there is nowhere left to grow.
    var nextExpansionCost: Int? { buyablePlots.isEmpty ? nil : CafeRoom.cost(number: expansionCount + 1) }
    var floor: SurfaceFinish { FloorStyle.resolve(floorID) }
    var wall: SurfaceFinish { WallStyle.resolve(wallpaper) }
    var owned: [String: Int] = [:]
    var report = DayReport(day: 1)
    var serviceBatches: [ServiceBatch]?
    /// Recipe practice, signature and daily special. Missing in saves from before the recipe book.
    var recipeBook: RecipeBook?
    var history: [DayReport] = []
    var journal = ["A little café. A fresh beginning. Ollie and Freddie are ready to help."]
    var event: GameEvent?
    var level: Int { min(5, 1 + reputation / 12) }
    var seats: Int { max(2, furniture.reduce(0) { $0 + Furniture.find($1.furnitureID).seats }) }
    var capacity: Int { 140 }
    var stored: Int { stock.reduce(0) { $0 + $1.quantity } }
    var pending: Int { deliveries.reduce(0) { $0 + $1.quantity } }
    var payroll: Int { staff.reduce(0) { $0 + $1.wage } }
    var clock: String {
        let minutes = 540 + tick * 9 / 5
        return String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
    static let maxReaders = 3
    static let readerRefillDelay = 110
    /// A comfy chair becomes a reading nook when a placed lamp shares or touches its tile.
    var readingNooks: [PlacedFurniture] {
        let lamps = furniture.filter { Furniture.find($0.furnitureID).category == .lamps }
        let nooks = furniture.filter { chair in
            Furniture.find(chair.furnitureID).isComfy && !isWallTile(column: chair.column, row: chair.row) &&
                lamps.contains { abs($0.column - chair.column) <= 1 && abs($0.row - chair.row) <= 1 }
        }
        return Array(nooks.sorted { ($0.row, $0.column) < ($1.row, $1.column) }.prefix(Self.maxReaders))
    }
    static func readerArrival(_ index: Int) -> Int { 40 + index * 35 }
    func readerIsSeated(_ index: Int) -> Bool {
        (phase == .service && tick >= Self.readerArrival(index)) || (phase == .review && report.served > 0)
    }
    func quantity(_ ingredient: String) -> Int { stock.filter { $0.ingredient == ingredient && $0.expires > day }.reduce(0) { $0 + $1.quantity } }
    func available(_ recipe: Recipe) -> Int { recipe.ingredients.map { quantity($0.key) / $0.value }.min() ?? 0 }
    mutating func note(_ text: String) { journal.insert(text, at: 0); journal = Array(journal.prefix(30)) }
    mutating func open() -> String? {
        guard phase == .preparation else { return "The café is already open." }
        guard staff.contains(where: { !$0.resting }) else { return "Give at least one cat a working shift first." }
        guard menu.contains(where: { item in item.enabled && Recipe.all.contains { $0.id == item.id && available($0) > 0 } }) else { return "Stock ingredients for at least one menu item before opening." }
        phase = .service
        tick = 0
        note("Day \(day): the door is open. Come in, get comfy.")
        return nil
    }
    @discardableResult
    mutating func advance(_ seconds: Int = 1, usual: String? = nil) -> MenuItem? {
        guard phase == .service else { return nil }
        var firstSale: MenuItem?
        for _ in 0..<max(0, seconds) {
            guard phase == .service else { break }
            tick += 1
            if tick % 60 == 0 {
                for index in staff.indices where !staff[index].resting {
                    staff[index].energy = max(20, staff[index].energy - 7)
                    if staff[index].role == staff[index].favorite { staff[index].morale = min(100, staff[index].morale + 1) }
                }
            }
            if tick % 8 == 0 { firstSale = serve(usual: usual) }
            for index in readingNooks.indices where tick == Self.readerArrival(index) || tick == Self.readerArrival(index) + Self.readerRefillDelay {
                serveReader(index)
            }
            if tick == FurnitureActivity.Kind.request.arrival || tick == FurnitureActivity.Kind.pastry.arrival {
                serveFurnitureVisit()
            }
            if tick == 100 {
                event = .init(title: "A little kindness", body: "A friend spots a neighbour sheltering from the rain. There is room for one more cup.", action: "Offer a warm welcome")
            }
            if tick == 130 { resolveEvent() }
            if tick >= Self.dayLength { close() }
        }
        return firstSale
    }
    private mutating func serve(usual: String?) -> MenuItem? {
        let enabled = orderRotation(menu.filter(\.enabled))
        let selection = enabled.isEmpty ? nil : enabled[(tick / 8 + day) % enabled.count]
        let before = report
        var firstSale: MenuItem?
        defer {
            // Keep the true totals. A named guest already has a portrait, so
            // the service plan replays only the other orders in this batch.
            let batch = ServiceBatch(tick: tick, recipeID: selection?.id,
                                     served: report.served - before.served, missed: report.missed - before.missed,
                                     neighbourServed: usual == nil ? nil : firstSale != nil)
            serviceBatches = Array((serviceBatches ?? []).suffix(2)) + [batch]
        }
        guard let standard = selection else { report.missed += 1; return nil }
        let preferred = usual.flatMap { id in
            enabled.first { item in
                guard item.id == id, let recipe = Recipe.find(id) else { return false }
                return item.price <= recipe.price + 4 && available(recipe) > 0
            }
        }
        let working = staff.filter { !$0.resting }
        let skill = working.reduce(0) { $0 + $1.skill }
        let tired = working.filter { $0.energy < 50 }.count
        let throughput = min(seats / 2, max(1, working.count + skill / 4 - tired))
        for order in 0..<max(1, throughput) {
            let item = order == 0 ? preferred ?? standard : standard
            guard let recipe = Recipe.find(item.id),
                  available(recipe) > 0, !working.isEmpty else { report.missed += 1; continue }
            // Price affects demand; fair base prices serve every arriving customer.
            if item.price > recipe.price + 4 && (tick / 8 + order) % 2 == 0 { report.missed += 1; continue }
            sell(item, recipe: recipe)
            if order == 0 { firstSale = item }
            // A guest who knows a learned pairing sometimes takes both. Same visit, one more plate.
            if (tick / 8 + order) % 2 == 1, let pair = pairingAddOn(for: recipe.id) {
                sell(pair.item, recipe: pair.recipe, addOn: true)
            }
        }
        stock.removeAll { $0.quantity <= 0 }
        return firstSale
    }
    private mutating func sell(_ item: MenuItem, recipe: Recipe, addOn: Bool = false) {
        var premium = false
        for (ingredient, count) in recipe.ingredients {
            var remaining = count
            let indexes = stock.indices.filter { stock[$0].ingredient == ingredient }.sorted { stock[$0].expires < stock[$1].expires }
            for index in indexes where remaining > 0 && stock[index].expires > day {
                let used = min(remaining, stock[index].quantity)
                if used > 0 && stock[index].quality > 1 { premium = true }
                stock[index].quantity -= used
                remaining -= used
            }
        }
        let signature = signatureDish == recipe.id
        let tip = practise(recipe.id)
        coins += item.price + tip
        report.revenue += item.price + tip
        if tip > 0 { report.tips = (report.tips ?? 0) + tip }
        if addOn { report.pairings = (report.pairings ?? 0) + 1 } else { report.served += 1 }
        reputation += (premium ? 2 : 1) + (signature ? 1 : 0)
    }
    /// Readers settle in with a warm drink and order one refill. With nothing warm in stock or
    /// fairly priced, they simply keep reading; a quiet nook is never a missed order.
    private mutating func serveReader(_ index: Int) {
        _ = serveOptionalOrder(readerPreferences(index))
    }

    mutating func serveOptionalOrder(_ preferences: [String]) -> MenuItem? {
        guard staff.contains(where: { !$0.resting }) else { return nil }
        for id in preferences {
            guard let item = menu.first(where: { $0.id == id && $0.enabled }),
                  let recipe = Recipe.all.first(where: { $0.id == id }),
                  available(recipe) > 0, item.price <= recipe.price + 4 else { continue }
            sell(item, recipe: recipe)
            stock.removeAll { $0.quantity <= 0 }
            return item
        }
        return nil
    }
    mutating func resolveEvent() {
        guard event != nil else { return }
        reputation += 2
        for index in staff.indices { staff[index].morale = min(100, staff[index].morale + 3) }
        note(event?.resolution ?? "A warm welcome made someone's rainy day a little brighter.")
        event = nil
    }
    mutating func close() {
        guard phase == .service else { return }
        resolveEvent()
        serviceBatches = nil
        phase = .review
        report.wages = payroll
        report.upkeep = 16
        coins -= report.wages + report.upkeep
        if coins < 120 {
            report.grant = 200 - coins
            coins = 200
            note("The neighbourhood café fund sent \(report.grant) coins. Everyone needs a helping paw sometimes.")
        }
        for index in staff.indices {
            staff[index].morale = min(100, staff[index].morale + staff[index].payBand * 2)
            if staff[index].resting { staff[index].energy = 100; staff[index].morale = min(100, staff[index].morale + 10) }
        }
        let readers = readingNooks.count
        if readers > 0 { note(readers == 1 ? "A reader lost the afternoon to a good book by lamplight." : "\(readers) readers lost the afternoon to good books by lamplight.") }
        note("Day \(day): \(report.served) happy visits, \(report.revenue) coins earned. Every cat has been paid.")
    }
    mutating func nextDay(season: CafeSeason? = nil) {
        guard phase == .review else { return }
        day += 1
        var waste = 0
        stock.removeAll { batch in
            if batch.expires <= day { waste += batch.quantity; return true }
            return false
        }
        report.waste = waste
        history.append(report)
        history = Array(history.suffix(30))
        if waste > 0 { note("\(waste) portions composted. Order smaller batches of fresh ingredients.") }
        for delivery in deliveries where delivery.arrival <= day {
            if let ingredient = Ingredient.all.first(where: { $0.id == delivery.ingredient }) {
                stock.append(.init(ingredient: ingredient.id, quantity: delivery.quantity, expires: day + ingredient.shelfLife, quality: delivery.quality))
            }
        }
        deliveries.removeAll { $0.arrival <= day }
        for index in staff.indices { staff[index].energy = min(100, staff[index].energy + 25) }
        discoverRecipes()
        chooseSpecial(season: season)
        tick = 0
        phase = .preparation
        report = DayReport(day: day)
    }
    mutating func order(_ ingredientID: String, quantity: Int, artisan: Bool) -> String? {
        guard phase == .preparation else { return "Place supply orders before opening." }
        guard let ingredient = Ingredient.all.first(where: { $0.id == ingredientID }), quantity > 0 else { return "Choose a valid order." }
        let cost = quantity * (ingredient.cost + (artisan ? 1 : 0))
        guard stored + pending + quantity <= capacity else { return "Your pantry holds \(capacity) portions, including incoming orders." }
        guard coins >= cost else { return "You need \(cost) coins for that order." }
        coins -= cost
        report.supplies += cost
        if artisan { deliveries.append(.init(ingredient: ingredientID, quantity: quantity, arrival: day + 1, quality: 2)) }
        else { stock.append(.init(ingredient: ingredientID, quantity: quantity, expires: day + ingredient.shelfLife, quality: 1)) }
        note("Ordered \(quantity) \(ingredient.name.lowercased()) from \(artisan ? "Moss & Meadow, arriving tomorrow" : "Acorn Co-op, delivered today").")
        return nil
    }
    mutating func hire(_ id: String, welcomedIDs: Set<String>? = nil, goodwill: Int? = nil) -> String? {
        guard phase == .preparation else { return "Welcome new staff before opening." }
        guard !staff.contains(where: { $0.id == id }), let cat = CatStaff.candidates.first(where: { $0.id == id }) else { return "This cat is already part of the team." }
        if let reason = cat.recruitmentMessage(welcomedIDs: welcomedIDs ?? Set(staff.map(\.id)), goodwill: goodwill ?? reputation) { return reason }
        guard staff.count < 6 else { return "Your little team is full." }
        staff.append(cat)
        note("\(cat.name) joined the café. Make yourself at home!")
        return nil
    }
    mutating func train(_ id: String) -> String? {
        guard phase == .preparation else { return "Save training for before service." }
        guard let index = staff.firstIndex(where: { $0.id == id }) else { return "Cat not found." }
        guard staff[index].skill < 5 else { return "Already a master of their craft." }
        guard coins >= 45 else { return "A training session costs 45 coins." }
        coins -= 45
        report.investments += 45
        staff[index].skill += 1
        staff[index].morale = min(100, staff[index].morale + 5)
        return nil
    }
    mutating func buy(_ id: String) -> String? {
        guard phase == .preparation else { return "Decorate before opening, while the café is quiet." }
        guard let item = Furniture.all.first(where: { $0.id == id }) else { return "Furniture not found." }
        guard coins >= item.price else { return "You need \(item.price) coins for this piece." }
        coins -= item.price
        report.investments += item.price
        owned[id, default: 0] += 1
        return nil
    }
    mutating func place(_ id: String, look: FurnitureLook? = nil, column: Int, row: Int) -> String? {
        guard phase == .preparation else { return "Decorate before opening." }
        if id == "garden-table" {
            guard CafeLayout.garden.contains(.init(column: column, row: row)) else { return "Choose a parasol spot beside the front steps." }
        } else if !contains(column: column, row: row) { return "Choose a spot inside the café." }
        guard owned[id, default: 0] > 0 else { return "Choose a piece from your collection first." }
        guard !furniture.contains(where: { $0.column == column && $0.row == row }) else { return "That spot is occupied. Store the existing piece first." }
        // Leave a clear corridor along the front of the café and behind the counter.
        guard !isWalkway(row) else { return "Keep this walkway clear for your cats." }
        let item = Furniture.find(id)
        if id == "window-counter" {
            guard CafeLayout(self).hasWindow(column, row) else { return "Choose a marked window away from the kitchen." }
        } else if item.category == .art || item.category == .boards {
            guard isWallTile(column: column, row: row) else { return "Wall pieces belong on the back wall." }
        } else {
            guard !isWallTile(column: column, row: row) else { return "Choose a spot on the café floor." }
        }
        owned[id, default: 0] -= 1
        furniture.append(.init(furnitureID: id, column: column, row: row, look: item.validLook(style: look?.style, palette: look?.palette)))
        return nil
    }
    /// Buys one 2×2 square that touches the café. Each square costs more than the last. Placed
    /// furniture keeps its tile; a wall piece whose wall has been knocked through moves back to
    /// the new wall in the same column, or into storage if that spot is taken.
    mutating func expand(_ plot: RoomPlot) -> String? {
        guard phase == .preparation else { return "Plan building work before opening, while the café is quiet." }
        if let problem = CafeRoom.problem(buying: plot, owned: plots) { return problem }
        let cost = CafeRoom.cost(number: expansionCount + 1)
        guard coins >= cost else { return "Save \(cost.formatted()) coins to expand the café." }
        coins -= cost
        report.investments += cost
        extraPlots = (extraPlots ?? []) + [plot]
        for index in furniture.indices.reversed() {
            let piece = furniture[index]
            guard piece.item.category == .art || piece.item.category == .boards,
                  !isWallTile(column: piece.column, row: piece.row) else { continue }
            var row = piece.row
            while !isWallTile(column: piece.column, row: row) { row -= 1 }
            if furniture.contains(where: { $0.column == piece.column && $0.row == row }) {
                owned[piece.furnitureID, default: 0] += 1
                furniture.remove(at: index)
            } else { furniture[index].row = row }
        }
        if furniture.contains(where: { $0.furnitureID == "window-counter" }) {
            let layout = CafeLayout(self)
            for piece in furniture where piece.furnitureID == "window-counter" && !layout.hasWindow(piece.column, piece.row) {
                storeFurniture(piece.id)
                note("The builders put a window counter in storage when its window moved.")
            }
        }
        note("The builders knocked through for a new corner \(CafeRoom.describe(plot)). \(cafeName) has more floor to fill.")
        return nil
    }
    /// Repainting, re-covering and rearranging what is already yours is always free.
    mutating func restyle(_ placedID: String, look: FurnitureLook) -> String? {
        guard phase == .preparation else { return "Decorate before opening." }
        guard let index = furniture.firstIndex(where: { $0.id == placedID }) else { return "Choose a piece in your café first." }
        let valid = furniture[index].item.validLook(style: look.style, palette: look.palette)
        furniture[index].style = valid.style
        furniture[index].palette = valid.palette
        return nil
    }
    mutating func setFloor(_ id: String) { floorID = FloorStyle.resolve(id).id }
    mutating func setWall(_ id: String) { wallpaper = WallStyle.resolve(id).id }
    /// Rewrites pieces, floors and walls saved before every piece had styles and colourways.
    /// Each placed piece keeps its position and the closest matching look; stored pieces keep their count.
    mutating func migrateLegacyDecor() {
        for index in furniture.indices {
            guard let legacy = LegacyDecor.furniture[furniture[index].furnitureID] else { continue }
            let look = furniture[index].look
            furniture[index].furnitureID = legacy.piece
            furniture[index].style = look.style
            furniture[index].palette = look.palette
        }
        for (id, count) in owned {
            guard let legacy = LegacyDecor.furniture[id] else { continue }
            owned[id] = nil
            if count > 0 { owned[legacy.piece, default: 0] += count }
        }
        floorID = floor.id
        wallpaper = wall.id
    }
    mutating func storeFurniture(_ id: String) {
        guard phase == .preparation, let item = furniture.first(where: { $0.id == id }) else { return }
        owned[item.furnitureID, default: 0] += 1
        furniture.removeAll { $0.id == id }
    }
}
