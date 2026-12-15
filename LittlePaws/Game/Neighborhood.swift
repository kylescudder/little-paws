import Foundation

struct CafeSite: Identifiable, Sendable {
    var id: String
    var name: String
    var description: String
    var price: Int
    var goodwill: Int
    var floor: String
    var wallpaper: String
    static let all: [CafeSite] = [
        .init(id: "bookshop", name: "The Reading Nook", description: "A rainy book café for stories, walnut shelves, and one more chapter.", price: 700, goodwill: 24, floor: "planks.walnut", wallpaper: "wainscot.blue"),
        .init(id: "garden", name: "Clover Garden", description: "A leafy tearoom with soft sage tiles and a seat in the sun.", price: 1100, goodwill: 70, floor: "checker.sage", wallpaper: "floral.sage")
    ]
}
struct ManagerPolicy: Codable, Sendable {
    var enabled = true
    var orderStock = true
    var arrangeRest = true
    var assignJobs = true
    var openAutomatically = true
    var premiumSupplier = false
    var dailyBudget = 180
    var stockTarget = 12
    var useForecast: Bool?
    var ordersForToday: Bool { useForecast == true && !premiumSupplier }
}
struct ManagerReport: Codable, Sendable {
    var day: Int
    var spent = 0
    var portionsOrdered = 0
    var notes: [String] = []
}
struct CafeLocation: Identifiable, Codable, Sendable {
    var id: String
    var state: GameState
    var managerID = ""
    var policy = ManagerPolicy()
    var managerReport: ManagerReport?
    var operating = false
    var regularVisits = 0
    var regularGiftGiven = false
    var regularName: String { id == "bookshop" ? "Pippin" : id == "garden" ? "Tansy" : "Hazel" }
    var friendship: String { ["A new face", "A familiar smile", "A favourite table", "Part of the family"][min(3,regularVisits)] }
    var managerName: String? { state.staff.first { $0.id == managerID }?.name }
}

/// Owns the shared clock and wallet. Cafés retain independent menus, teams and rooms.
struct Neighborhood: Codable, Sendable {
    var version = 2
    var activeID = "home"
    var coins = 900
    var phase: DayPhase = .preparation
    var tick = 0
    var locations = [CafeLocation(id: "home", state: GameState())]
    var milestones: [String] = []
    var weather: CafeWeather?
    // Missing in existing saves, and after the player skips or finishes the guide.
    var firstDayGuide: FirstDayGuide?
    var goodwill: Int { locations.reduce(0) { $0 + $1.state.reputation } }
    var activeIndex: Int { locations.firstIndex { $0.id == activeID } ?? 0 }
    var welcomedCatIDs: Set<String> { Set(locations.flatMap { $0.state.staff.map(\.id) }) }
    var unassignedCats: [CatStaff] {
        CatStaff.candidates.filter { !welcomedCatIDs.contains($0.id) }
    }
    func recruitmentMessage(for cat: CatStaff) -> String? {
        cat.recruitmentMessage(welcomedIDs: welcomedCatIDs, goodwill: goodwill)
    }
    var activeGame: GameState {
        get {
            var state = locations[activeIndex].state
            state.coins = coins
            state.market = activeID
            return state
        }
        set {
            coins = newValue.coins
            locations[activeIndex].state = newValue
            // GameStore's existing single-café actions keep the world clock aligned.
            if locations.count == 1 { phase = newValue.phase; tick = newValue.tick }
        }
    }
    init() {}
    init(legacy: GameState) {
        coins = legacy.coins
        phase = legacy.phase
        tick = legacy.tick
        locations = [.init(id: "home", state: legacy, operating: legacy.phase == .service)]
        migrateLegacyStaff()
    }
    /// Bring every café's furniture, floor and walls into the customisable catalogue.
    mutating func migrateLegacyDecor() {
        for index in locations.indices { locations[index].state.migrateLegacyDecor() }
    }
    /// Change identity metadata only; keep every employed cat's care, training and assignment.
    mutating func migrateLegacyStaff() {
        let legacyIDs = ["miso", "mochi", "pepper", "clover", "pudding", "fig", "biscuit", "maple"]
        var employed = welcomedCatIDs
        for location in locations.indices {
            for index in locations[location].state.staff.indices {
                let oldID = locations[location].state.staff[index].id
                guard let position = legacyIDs.firstIndex(of: oldID) else { continue }
                let identity = CatStaff.candidates[position]
                // A mixed save can already contain the replacement. Keep its older friend too.
                guard !employed.contains(identity.id) else { continue }
                locations[location].state.staff[index].id = identity.id
                locations[location].state.staff[index].name = identity.name
                locations[location].state.staff[index].personality = identity.personality
                locations[location].state.staff[index].color = identity.color
                locations[location].state.staff[index].favorite = identity.favorite
                if locations[location].managerID == oldID { locations[location].managerID = identity.id }
                employed.insert(identity.id)
            }
        }
    }
    mutating func visit(_ id: String) -> String? {
        guard locations.contains(where: { $0.id == id }) else { return "That café isn't open yet." }
        activeID = id
        return nil
    }
    mutating func expand(_ id: String) -> String? {
        guard phase == .preparation else { return "Plan a new café before opening for the day." }
        guard !locations.contains(where: { $0.id == id }), let site = CafeSite.all.first(where: { $0.id == id }) else { return "That café already belongs to your neighbourhood." }
        guard goodwill >= site.goodwill else { return "Build \(site.goodwill) neighbourhood goodwill to unlock this spot." }
        guard coins >= site.price else { return "Save \(site.price) coins to furnish and open this café." }
        var welcomed = welcomedCatIDs
        var friends: [CatStaff] = []
        for cat in unassignedCats.prefix(2) {
            guard cat.recruitmentMessage(welcomedIDs: welcomed, goodwill: goodwill) == nil else { break }
            friends.append(cat)
            welcomed.insert(cat.id)
        }
        coins -= site.price
        locations[activeIndex].state.report.investments += site.price
        var state = GameState()
        state.market = id
        state.cafeName = site.name
        state.day = locations[activeIndex].state.day
        state.stock = Ingredient.all.map { StockBatch(ingredient: $0.id, quantity: 14, expires: state.day + $0.shelfLife, quality: 1) }
        state.report = DayReport(day: state.day)
        state.floorID = site.floor
        state.wallpaper = site.wallpaper
        state.staff = friends
        state.signColor = id == "garden" ? "7F9275" : "8F9FA9"
        state.journal = [friends.isEmpty ? "\(site.name) is ready to decorate. Move a friend here through Places before opening." : "\(site.name) is open. \(friends.map(\.name).joined(separator: " and ")) have come to make it their own."]
        let garden = id == "garden"
        state.furniture = state.furniture.map { placed in
            var piece = placed
            let themed: (String, FurnitureLook)? = switch piece.item.category {
            case .tables: garden ? ("cloth-table", .init(style: "floral", palette: "sage")) : ("wood-table", .init(style: "farmhouse", palette: "walnut"))
            case .lamps: garden ? ("floor-lamp", .init(style: "lantern", palette: "cream")) : ("floor-lamp", .init(style: "library", palette: "emerald"))
            case .art: garden ? ("framed-print", .init(style: "botanical", palette: "oak")) : ("framed-print", .init(style: "moonrise", palette: "walnut"))
            case .boards: garden ? ("menu-board", .init(style: "paper", palette: "oak")) : ("menu-board", .init(style: "chalk", palette: "walnut"))
            case .plants: garden ? ("plant-large", .init(style: "olive", palette: "sage")) : ("plant-large", .init(style: "palm", palette: "cream"))
            default: nil
            }
            if let themed { piece.furnitureID = themed.0; piece.style = themed.1.style; piece.palette = themed.1.palette }
            return piece
        }
        if garden { state.furniture.append(.init(furnitureID: "plant-small", column: 0, row: 3, look: .init(style: "fern", palette: "terracotta"))) }
        else { state.furniture.append(.init(furnitureID: "bookshelf", column: 0, row: 3, look: .init(style: "very-neat", palette: "walnut"))) }
        locations.append(.init(id: id, state: state))
        locations[0].state.note("A new place to belong: \(site.name). Visit through Places whenever you like.")
        return nil
    }
    mutating func hire(_ id: String) -> String? {
        guard unassignedCats.contains(where: { $0.id == id }) else { return "This cat already works at one of your cafés. Move them through Places." }
        var state = activeGame
        let error = state.hire(id, welcomedIDs: welcomedCatIDs, goodwill: goodwill)
        activeGame = state
        return error
    }
    mutating func transfer(_ catID: String, to destinationID: String) -> String? {
        guard phase == .preparation else { return "Arrange moves before opening for the day." }
        let source = activeIndex
        guard let destination = locations.firstIndex(where: { $0.id == destinationID }), source != destination else { return "Choose another café." }
        guard locations[destination].state.staff.count < 6 else { return "That café already has a full team." }
        guard locations[source].managerID != catID else { return "Step this cat down as manager before moving them." }
        guard let cat = locations[source].state.staff.first(where: { $0.id == catID }) else { return "This cat isn't at your current café." }
        locations[source].state.staff.removeAll { $0.id == catID }
        locations[destination].state.staff.append(cat)
        locations[destination].state.note("\(cat.name) moved here. A fresh corner to call home.")
        return nil
    }
    mutating func promote(_ catID: String) -> String? {
        guard phase == .preparation else { return "Plan promotions before service." }
        let i = activeIndex
        guard let cat = locations[i].state.staff.firstIndex(where: { $0.id == catID }) else { return "Choose a cat at this café." }
        guard locations[i].state.staff[cat].skill >= 2 else { return "Give this cat a training session first (skill 2)." }
        guard locations[i].managerID != catID else { return "Already looking after this café." }
        guard coins >= 60 else { return "Manager training and a welcome notebook cost 60 coins." }
        if !locations[i].managerID.isEmpty { stepDown() }
        coins -= 60
        locations[i].state.report.investments += 60
        locations[i].managerID = catID
        locations[i].state.staff[cat].role = "Manager"
        locations[i].state.staff[cat].payBand = max(1, locations[i].state.staff[cat].payBand)
        locations[i].state.note("\(locations[i].state.staff[cat].name) is our manager. More trust, fairer pay, and a very small notebook.")
        return nil
    }
    mutating func stepDown() {
        guard phase == .preparation else { return }
        let i = activeIndex
        if let cat = locations[i].state.staff.firstIndex(where: { $0.id == locations[i].managerID }) {
            locations[i].state.staff[cat].role = locations[i].state.staff[cat].favorite
        }
        locations[i].managerID = ""
    }
    mutating func prepareManager(at index: Int) {
        guard phase == .preparation, locations.indices.contains(index) else { return }
        let location = locations[index]
        guard !location.managerID.isEmpty, location.policy.enabled,
              location.state.staff.contains(where: { $0.id == location.managerID }) else { return }
        var state = location.state
        state.coins = coins
        state.market = location.id
        let policy = location.policy
        var report = location.managerReport?.day == state.day ? location.managerReport! : ManagerReport(day: state.day)
        report.notes = []
        if policy.assignJobs {
            for i in state.staff.indices where state.staff[i].id != location.managerID { state.staff[i].role = state.staff[i].favorite }
            report.notes.append("Everyone has a favourite job.")
        }
        if policy.arrangeRest {
            // Tired cats, including the manager, can rest; keep the freshest cat on shift.
            for i in state.staff.indices {
                state.staff[i].resting = state.staff[i].energy < 55
            }
            if state.staff.allSatisfy(\.resting), let freshest = state.staff.indices.max(by: { state.staff[$0].energy < state.staff[$1].energy }) { state.staff[freshest].resting = false }
            report.notes.append("\(state.staff.filter(\.resting).count) paid rest day(s) arranged.")
        }
        if policy.orderStock && policy.ordersForToday {
            let before = state.stored
            let budget = max(0, policy.dailyBudget - report.spent)
            _ = state.fillPantry(budget: budget)
            report.spent += coins - state.coins
            report.portionsOrdered += state.stored - before
            report.notes.append("\(report.portionsOrdered) portions ordered; \(report.spent)/\(policy.dailyBudget) coins used today.")
            if state.forecast().report.service?.short ?? 0 > 0 {
                report.notes.append("Some orders still need stock. Check the budget and pantry space.")
            }
        } else if policy.orderStock {
            let ingredients = Set(state.menu.filter(\.enabled).flatMap { item in Recipe.all.first(where: { $0.id == item.id })?.ingredients.keys.map { $0 } ?? [] })
            for id in ingredients.sorted() {
                guard let ingredient = Ingredient.all.first(where: { $0.id == id }) else { continue }
                let incoming = state.deliveries.filter { $0.ingredient == id }.reduce(0) { $0 + $1.quantity }
                let needed = max(0, policy.stockTarget - state.quantity(id) - incoming)
                let cost = ingredient.cost + (policy.premiumSupplier ? 1 : 0)
                let count = min(needed, max(0, policy.dailyBudget-report.spent)/cost, max(0,state.capacity-state.stored-state.pending), state.coins/cost)
                if count > 0, state.order(id, quantity: count, artisan: policy.premiumSupplier) == nil {
                    report.spent += count*cost
                    report.portionsOrdered += count
                }
                // Premium deliveries arrive tomorrow. Buy a small local bridge if empty today.
                if policy.premiumSupplier && state.quantity(id) == 0 {
                    let bridge = min(5, max(0,policy.dailyBudget-report.spent)/ingredient.cost, max(0,state.capacity-state.stored-state.pending), state.coins/ingredient.cost)
                    if bridge > 0, state.order(id,quantity:bridge,artisan:false) == nil {
                        report.spent += bridge*ingredient.cost
                        report.portionsOrdered += bridge
                    }
                }
            }
            report.notes.append("\(report.portionsOrdered) portions ordered; \(report.spent)/\(policy.dailyBudget) coins used today.")
            if ingredients.contains(where: { state.quantity($0) < policy.stockTarget }) { report.notes.append("Some shelves are below target. Check budget, deliveries, and pantry space.") }
        }
        coins = state.coins
        locations[index].state = state
        locations[index].managerReport = report
    }
    mutating func openDay() -> String? {
        guard phase == .preparation else { return "Today's service has already started." }
        let selected = activeIndex
        // Check the selected café first; an error does not open other locations.
        prepareManager(at: selected)
        var active = activeGame
        if let error = active.open() { return error }
        activeGame = active
        // activeGame synchronizes the phase in a one-café world.
        phase = .preparation
        for i in locations.indices where i != selected { prepareManager(at: i) }
        for i in locations.indices {
            var state = locations[i].state
            state.coins = coins
            state.market = locations[i].id
            let shouldOpen = i == selected || (!locations[i].managerID.isEmpty && locations[i].policy.enabled && locations[i].policy.openAutomatically)
            if i == selected { locations[i].operating = true }
            else if shouldOpen { locations[i].operating = state.open() == nil }
            else { locations[i].operating = false }
            if !locations[i].operating { state.note("A quiet day here. The team is still paid; appoint a manager to open while you're away.") }
            state.phase = .service
            state.tick = 0
            locations[i].state = state
        }
        phase = .service
        tick = 0
        return nil
    }
    mutating func advance(_ seconds: Int) {
        guard phase == .service else { return }
        for _ in 0..<max(0,seconds) {
            guard phase == .service else { break }
            tick += 1
            for i in locations.indices {
                var state = locations[i].state
                state.coins = coins
                if locations[i].operating {
                    state.advance()
                    if tick == 100 {
                        let regular = locations[i].regularName
                        let visits = locations[i].regularVisits
                        let story = visits == 0 ? "\(regular) peeks through the door. ‘This looks like somewhere I could belong.’" : visits == 1 ? "\(regular) is back with a book and a shy wave. ‘The usual, if you remember?’" : visits == 2 ? "\(regular) has brought a little drawing of the café. ‘I made this for you.’" : "\(regular) settles into a favourite corner. ‘It feels like home in here.’"
                        state.event = .init(title: "\(regular)'s little visit", body: story, action: "Save a favourite seat", resolution: "\(regular) found a favourite seat and another reason to come back.")
                    }
                }
                else {
                    state.tick = tick
                    if tick >= GameState.dayLength {
                        // A closed café is a paid rest day, not a way to avoid wages.
                        for c in state.staff.indices { state.staff[c].resting = true }
                        state.close()
                    }
                }
                coins = state.coins
                locations[i].state = state
            }
            if tick >= GameState.dayLength { phase = .review; awardMilestones() }
        }
    }
    mutating func nextDay(season: CafeSeason = .summer) {
        guard phase == .review else { return }
        firstDayGuide = nil
        weather?.advance(season: season)
        for i in locations.indices {
            locations[i].state.nextDay()
            locations[i].operating = false
        }
        phase = .preparation
        tick = 0
    }
    private mutating func awardMilestones() {
        for i in locations.indices where locations[i].state.report.served > 0 {
            locations[i].regularVisits += 1
            if locations[i].regularVisits >= 3 && !locations[i].regularGiftGiven {
                locations[i].regularGiftGiven = true
                locations[i].state.owned["gallery-trio", default: 0] += 1
                locations[i].state.note("\(locations[i].regularName) brought a framed drawing for your walls. Find it in your owned wall art. You're part of their story now.")
            }
        }
        let goals: [(String,Bool,Int,String)] = [
            ("first-week",locations[0].state.day >= 7,150,"One whole week of warm welcomes. The neighbours left 150 coins and a thank-you card."),
            ("three-cafes",locations.count == 3,250,"Three little places to belong. The neighbourhood celebrates with 250 coins for your next creative idea."),
            ("trusted-team",locations.count == 3 && locations.allSatisfy { !$0.managerID.isEmpty },300,"Every café has a trusted cat manager. A neighbourhood full of helping paws: 300 coins, and endless days to make your own.")
        ]
        for (id,complete,reward,note) in goals where complete && !milestones.contains(id) {
            milestones.append(id)
            coins += reward
            locations[0].state.report.reward = (locations[0].state.report.reward ?? 0) + reward
            locations[0].state.note(note)
        }
    }
}
