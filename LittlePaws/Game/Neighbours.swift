import Foundation

enum Neighbour: String, CaseIterable, Identifiable, Sendable {
    case hazel, basil, fern, sable, otters, lark, pippin, tansy
    var id: String { rawValue }
    var name: String { self == .otters ? "Dot & Fig" : rawValue.capitalized }
    var cafeID: String {
        switch self {
        case .pippin: "bookshop"
        case .tansy: "garden"
        default: "home"
        }
    }

    // One rotating visitor joins the resident at the original café. Birthdays
    // line up with those rounds, including separate dates for the two otters.
    static let rounds: [Neighbour] = [.basil, .fern, .sable, .otters, .lark]
    var birthdays: [(name: String, day: Int)] {
        switch self {
        case .hazel: [(name, 4)]
        case .pippin: [(name, 12)]
        case .tansy: [(name, 17)]
        case .basil: [(name, 6)]
        case .fern: [(name, 22)]
        case .sable: [(name, 13)]
        case .otters: [("Dot", 9), ("Fig", 24)]
        case .lark: [(name, 30)]
        }
    }
    func nextBirthday(_ date: Int, from day: Int) -> Int {
        day + (date - 1 + 30 - (day - 1) % 30) % 30
    }
    func birthday(on day: Int) -> String? {
        birthdays.first { nextBirthday($0.day, from: day) == day }?.name
    }
    var arrival: Int {
        switch self {
        case .pippin: 16
        case .tansy: 24
        case .hazel: 32
        case .basil, .otters: 40
        case .fern, .sable: 48
        case .lark: 56
        }
    }
    var usual: String {
        switch self {
        case .hazel, .sable: "latte"
        case .basil, .tansy: "tea"
        case .pippin, .fern: "bun"
        case .otters: "cake"
        case .lark: "cocoa"
        }
    }
}

struct FriendshipPage: Codable, Sendable {
    struct Memory: Codable, Sendable {
        let day: Int
        let text: String
    }
    var memories: [Memory] = []
    var choice: StoryChoice?
    var inProgress = false
    var finished = false
    var canAnswer: Bool { visits >= 2 && choice == nil }
    var visits = 0
    var lastOrder: String?
    var lastRecipe: String?
    var birthdayDay: Int?
    var cardSigned = false
    var lastCardDay: Int?
    var gifts: [String] = []
}

extension CafeLocation {
    var resident: Neighbour { id == "bookshop" ? .pippin : id == "garden" ? .tansy : .hazel }

    func page(for neighbour: Neighbour) -> FriendshipPage {
        var page = scrapbook?[neighbour.id] ?? FriendshipPage()
        // These two fields remain authoritative, even on a pre-scrapbook save
        // whose gallery has already been placed on the wall.
        if neighbour == resident {
            page.visits = regularVisits
            if regularGiftGiven && !page.gifts.contains("gallery-trio") {
                page.gifts.insert("gallery-trio", at: 0)
            }
        }
        return page
    }

    fileprivate mutating func save(_ page: FriendshipPage, for neighbour: Neighbour) {
        if scrapbook == nil { scrapbook = [:] }
        scrapbook?[neighbour.id] = page
    }

    var todaysNeighbours: [Neighbour] {
        guard id == "home" else { return [resident] }
        let rounds = Neighbour.rounds
        return [resident, rounds[(state.day - 1) % rounds.count]]
    }

    var seatedNeighbours: [Neighbour] {
        guard operating, state.phase == .service else { return [] }
        return todaysNeighbours.filter { state.tick >= $0.arrival }
    }

    mutating func serveNeighbours(at tick: Int, state: inout GameState, weather: WeatherKind = .clear) {
        guard tick % 8 == 0, let guest = todaysNeighbours.first(where: { $0.arrival == tick }) else {
            state.advance(weather: weather)
            return
        }
        var page = page(for: guest)
        let sale = state.advance(usual: guest.usual, weather: weather)
        page.lastOrder = sale?.name
        page.lastRecipe = sale?.id
        save(page, for: guest)
    }

    mutating func answer(_ guest: Neighbour, with choice: StoryChoice) -> String? {
        var page = page(for: guest)
        guard page.canAnswer else { return "There’s no question waiting on this page." }
        page.choice = choice
        let reply = "We chose “\(guest.story.path(choice).answer)” for \(guest.name)."
        page.memories.append(.init(day: state.day, text: reply))
        state.note(reply)
        save(page, for: guest)
        return nil
    }

    mutating func finishVisits() {
        guard operating, state.report.served > 0 else { return }
        for guest in todaysNeighbours {
            var page = page(for: guest)
            page.visits += 1
            let story = guest.story
            if page.visits == 1 {
                page.memories.append(.init(day: state.day, text: story.meeting))
            } else if page.visits == 2 {
                page.memories.append(.init(day: state.day, text: story.question))
                state.note("\(guest.name) left a question in the friendship scrapbook.")
            }
            if guest == resident {
                regularVisits = page.visits
                if regularVisits >= 3 && !regularGiftGiven {
                    regularGiftGiven = true
                    page.gifts.append("gallery-trio")
                    state.owned["gallery-trio", default: 0] += 1
                    let drawing = "\(guest.name) brought a framed drawing. Find the gallery trio in your owned wall art."
                    page.memories.append(.init(day: state.day, text: drawing))
                    state.note(drawing)
                }
            }
            if let choice = page.choice, !page.finished {
                let path = story.path(choice)
                if !page.inProgress {
                    page.inProgress = true
                    page.memories.append(.init(day: state.day, text: path.progress))
                    state.note(path.progress)
                } else if page.visits >= (guest == resident ? 5 : 4) {
                    page.finished = true
                    page.gifts.append(path.gift)
                    state.owned[path.gift, default: 0] += 1
                    page.memories.append(.init(day: state.day, text: path.ending))
                    state.note(path.ending)
                }
            }
            if let name = guest.birthday(on: state.day) {
                page.birthdayDay = state.day
                if page.cardSigned {
                    page.lastCardDay = state.day
                    page.cardSigned = false
                    state.note("\(name) took home our birthday card, signed with two tiny pawprints.")
                } else {
                    state.note("A candle in a saucer and a birthday wish for \(name).")
                }
            }
            save(page, for: guest)
        }
    }
}

extension Neighborhood {
    mutating func signCard(for guest: Neighbour) -> String? {
        guard let index = locations.firstIndex(where: { $0.id == guest.cafeID }) else {
            return "Open this café to meet its neighbours."
        }
        var page = locations[index].page(for: guest)
        guard page.visits > 0, !page.cardSigned else { return "No card to sign just yet." }
        page.cardSigned = true
        locations[index].save(page, for: guest)
        return nil
    }

    mutating func answer(_ guest: Neighbour, with choice: StoryChoice) -> String? {
        guard let index = locations.firstIndex(where: { $0.id == guest.cafeID }) else {
            return "Open this café to meet its neighbours."
        }
        return locations[index].answer(guest, with: choice)
    }
}

extension CafeLocation {
    var neighbourEvent: GameEvent {
        let guests = todaysNeighbours
        let guest = guests.first { $0.birthday(on: state.day) != nil }
            ?? guests.first { self.page(for: $0).canAnswer }
            ?? guests[(state.day - 1) % guests.count]
        let page = page(for: guest)
        let birthday = guest.birthday(on: state.day)
        let story = guest.story
        let body: String
        if let birthday {
            body = "A candle in a saucer and a birthday wish for \(birthday)."
        } else if page.canAnswer {
            body = story.question
        } else if let choice = page.choice {
            let path = story.path(choice)
            body = page.finished ? path.habit : path.progress
        } else {
            body = page.visits == 0 ? story.meeting : story.question
        }
        return GameEvent(title: guest.name, body: body,
                         action: birthday.map { "Happy birthday, \($0)!" } ?? "Visit \(guest.name)",
                         resolution: "\(guest.name) · \(body)", neighbourID: guest.id)
    }

    struct NeighbourTable {
        let guest: Neighbour
        let column: Int
        let row: Int
    }

    /// Prefer a real table towards the favourite corner. Without enough tables,
    /// meet at the far end of the back aisle, clear of the six staff stations.
    var neighbourTables: [NeighbourTable] {
        neighbourReservations.filter { state.tick >= $0.guest.arrival }
    }

    var neighbourReservations: [NeighbourTable] {
        guard operating, state.phase == .service else { return [] }
        var free = state.furniture.filter { $0.item.category == .tables }
        return todaysNeighbours.enumerated().map { index, guest in
            let seat = page(for: guest).seat(for: guest)
            let left = seat == .frontLeft || seat == .backLeft
            let back = seat == .backLeft || seat == .backRight
            guard let best = free.indices.min(by: { a, b in
                let lhs = free[a], rhs = free[b]
                if lhs.row == rhs.row { return left ? lhs.column < rhs.column : lhs.column > rhs.column }
                return back ? lhs.row < rhs.row : lhs.row > rhs.row
            }) else { return NeighbourTable(guest: guest, column: 8 + index, row: 1) }
            let table = free.remove(at: best)
            return NeighbourTable(guest: guest, column: table.column, row: table.row)
        }
    }
}

extension FriendshipPage {
    func seat(for guest: Neighbour) -> FavouriteSeat {
        if inProgress, let choice { return guest.story.path(choice).seat }
        return guest.story.seat
    }
}
