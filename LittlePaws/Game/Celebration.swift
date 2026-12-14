import Foundation

/// An optional neighbourhood gathering. Dates are suggestions: every invitation can be
/// hosted on any café day, replayed as often as the player likes, and never expires.
struct Invitation: Identifiable, Sendable {
    enum Kind: String, Codable, Sendable, CaseIterable {
        case blossom, garden, market, christmas, books, tea, baking, poetry
        case birthday, neighbour, anniversary
    }

    let kind: Kind
    let title: String
    /// The next suggested café day, or nil when it waits for its season or weather.
    let nextDay: Int?
    var guestID: String?
    var guestName: String?
    var id: String { guestID.map { "\(kind.rawValue).\($0)" } ?? kind.rawValue }
    var theme: CelebrationTheme { kind.theme }
}

/// Data for one kind of gathering. New stories, recipes and keepsake furniture are added here
/// without touching the simulation. `{guest}` and `{cafe}` are filled in when it is hosted.
struct CelebrationTheme: Sendable {
    struct Repeat: Sendable { let first: Int; let every: Int }

    let title: String
    let invitation: String
    /// Told in turn, one per hosting, so replays read differently.
    let stories: [String]
    let symbol: String
    /// Garland colours drawn over the back wall when the player chooses decorations.
    let colors: [String]
    var orderTick = 60
    var portions = 1
    var specialPrefix: String?
    /// Only recipes using this ingredient can be the special (baking needs flour).
    var needsIngredient: String?
    /// Preferred specials, first enabled one wins. The player can always choose another.
    var suggested: [String] = []
    /// Furniture given once per café, the first time this kind of gathering is hosted there.
    var keepsake: String?
    var season: CafeSeason?
    var weather: WeatherKind?
    var schedule: Repeat?

    func fill(_ text: String, guest: String?, cafe: String) -> String {
        text.replacingOccurrences(of: "{guest}", with: guest ?? "a friend").replacingOccurrences(of: "{cafe}", with: cafe)
    }
    func story(_ times: Int, guest: String?, cafe: String) -> String {
        fill(stories[(max(1, times) - 1) % stories.count], guest: guest, cafe: cafe)
    }
    func special(_ name: String) -> String { specialPrefix.map { "\($0) · \(name)" } ?? name }
    /// Cafés expanded to the left have negative columns, so wrap the index into range.
    func garlandColor(column: Int, flag: Int) -> String {
        let count = colors.count
        return colors[((column * 5 + flag) % count + count) % count]
    }
}

extension Invitation.Kind {
    var theme: CelebrationTheme { CelebrationTheme.all[self] ?? CelebrationTheme.all[.books]! }

    /// Enabled items from this café's own menu, with the player's own recipe names.
    func specials(in game: GameState) -> [MenuItem] {
        let need = theme.needsIngredient
        return game.menu.filter { item in
            guard item.enabled, let recipe = Recipe.all.first(where: { $0.id == item.id }) else { return false }
            return need == nil || recipe.ingredients[need!] != nil
        }
    }

    func suggestedSpecial(in game: GameState) -> String? {
        let options = specials(in: game).map(\.id)
        return theme.suggested.first { options.contains($0) }
    }
}

extension CelebrationTheme {
    static let all: [Invitation.Kind: CelebrationTheme] = [
        .blossom: .init(
            title: "Blossom festival",
            invitation: "The cherry tree by the bus stop is in flower. Neighbours would love a cup under the petals.",
            stories: ["We pressed the last pink petal inside the café ledger.",
                      "A petal landed in a cup and nobody had the heart to fish it out."],
            symbol: "camera.macro", colors: ["F2C6CF", "FFF3EA", "D98E9E"],
            suggested: ["tea", "cake"], keepsake: "plant-small", season: .spring),
        .garden: .init(
            title: "Summer garden party",
            invitation: "Long evenings, open doors and lemonade-coloured light. Everyone is welcome.",
            stories: ["A tiny snail came to tea. We gave it the shadiest leaf.",
                      "Someone hummed the whole afternoon and the cats purred along."],
            symbol: "sun.max", colors: ["9CAF88", "E7C46A", "F3E6CC"],
            suggested: ["cake", "tea"], keepsake: "bunting", season: .summer),
        .market: .init(
            title: "Autumn market",
            invitation: "Stalls of apples and wool line the street. A warm cup goes a long way.",
            stories: ["The fruit seller traded us a russet apple for a drawing of her stall.",
                      "A knitted scarf was left on a chair, with a note: ‘for whoever is cold’."],
            symbol: "leaf", colors: ["B5653F", "D7AE50", "8E5E52"],
            suggested: ["cocoa", "bun"], keepsake: "rug", season: .autumn),
        .christmas: .init(
            title: "Christmas café",
            invitation: "Paper stars, warm spices and a festive menu. Come as you are.",
            stories: ["We folded the last paper star around a wish for next year.",
                      "Carollers sang one verse at the door and three more inside."],
            symbol: "star", colors: ["B54A44", "3F6B4E", "E7C46A"],
            specialPrefix: "Holly & spice", suggested: ["cocoa", "latte"], keepsake: "bunting", season: .winter),
        .books: .init(
            title: "Book club",
            invitation: "This week’s book has a cat on the cover. Everyone has opinions about the ending.",
            stories: ["Everyone chose a different ending. We tucked all of them into the book.",
                      "Nobody finished the book. Everybody agreed it was a lovely evening."],
            symbol: "books.vertical", colors: ["4F6A8A", "F3E6CC", "A35D4C"],
            suggested: ["latte", "cocoa"], keepsake: "noticeboard", schedule: .init(first: 2, every: 7)),
        .tea: .init(
            title: "Afternoon tea",
            invitation: "A table for two is booked for half past three. Tiny sandwiches are optional.",
            stories: ["Two old friends drew a little map of their first walk here on a napkin.",
                      "They stayed until the pot went cold, then asked for another."],
            symbol: "cup.and.saucer", colors: ["E3B5B0", "FFF3EA", "9CAF88"],
            orderTick: 180, portions: 2, suggested: ["tea", "cake"], keepsake: "framed-print", schedule: .init(first: 4, every: 7)),
        .baking: .init(
            title: "Baking competition",
            invitation: "Neighbours bring their best bakes. The cats are very serious judges.",
            stories: ["The judges tied a gold ribbon round the tiniest pawprint in the flour.",
                      "Every entry won a prize. The cats insisted."],
            symbol: "birthday.cake", colors: ["E7C46A", "F3E6CC", "C08A55"],
            needsIngredient: "flour", suggested: ["bun", "cookie", "cake"], keepsake: "pastry-case", schedule: .init(first: 6, every: 7)),
        .poetry: .init(
            title: "Rainy-day poetry",
            invitation: "Rain on the windows means poems at the counter. Bring a verse or just listen.",
            stories: ["A verse for the window: ‘Little drops, little paws, a hush between the two.’",
                      "Someone read a poem about puddles. Someone else read one about boots."],
            symbol: "cloud.rain", colors: ["8AA6C8", "EDE6D8", "6F7F96"],
            suggested: ["cocoa", "tea"], keepsake: "wall-clock", weather: .rain),
        .birthday: .init(
            title: "{guest}’s birthday",
            invitation: "A small surprise for {guest}. Paper crowns are entirely optional.",
            stories: ["A chorus of purrs, a wish and a card for {guest} signed with every paw.",
                      "{guest} pretended not to notice the surprise and then sat on the card."],
            symbol: "gift", colors: ["D98E8E", "E7C46A", "9CAF88", "8AA6C8", "B9A3C9"],
            suggested: ["cake", "bun"], keepsake: "framed-print"),
        .neighbour: .init(
            title: "{guest}’s birthday",
            invitation: "{guest} has a birthday coming. A favourite seat and a candle would make their day.",
            stories: ["We passed a birthday book for {guest} round the tables. Even the last page was full.",
                      "{guest} blew out the candle and wished for ‘more days exactly like this’."],
            symbol: "gift", colors: ["D98E8E", "F3E6CC", "E7C46A"],
            suggested: ["cake", "latte"], keepsake: "gallery-trio"),
        .anniversary: .init(
            title: "{cafe} anniversary",
            invitation: "Another four weeks of {cafe}. Time to remember the first morning.",
            stories: ["We found our very first receipt and framed a copy for the scrapbook.",
                      "The regulars told the story of the first day, each a little differently."],
            symbol: "sparkles", colors: ["E7C46A", "FFF3EA", "B27C48"],
            suggested: ["latte", "cake"], keepsake: "noticeboard")
    ]
}

struct CelebrationBooking: Codable, Sendable {
    let id: String
    let kind: Invitation.Kind
    let title: String
    var guestName: String?
    let day: Int
    let recipeID: String?
    let decorations: Bool
    var served: [String] = []
    /// Set at closing. The garland stays up for the evening and comes down next morning.
    var hosted = false
}

struct CelebrationCard: Identifiable, Codable, Sendable {
    let id: String
    let kind: Invitation.Kind
    let title: String
    var day: Int
    var story: String
    var times = 1
    /// The keepsake piece that arrived with the first gathering of this kind, if any.
    var gift: String?
}

extension Neighborhood {
    /// The calendar for one café. Reading it never changes the weather, the clock or a save.
    func invitations(season: CafeSeason?, at index: Int? = nil) -> [Invitation] {
        let i = index ?? activeIndex
        let cafe = locations[i]
        let day = cafe.state.day
        func next(_ first: Int, every: Int) -> Int {
            day <= first ? first : day + (every - (day - first) % every) % every
        }
        var list: [Invitation] = []
        for kind in Invitation.Kind.allCases {
            let theme = kind.theme
            switch kind {
            case .birthday:
                let cats = locations.flatMap(\.state.staff)
                for (position, cat) in cats.enumerated() {
                    let order = CatStaff.candidates.firstIndex { $0.id == cat.id } ?? CatStaff.candidates.count + position
                    list.append(.init(kind: kind, title: theme.fill(theme.title, guest: cat.name, cafe: cafe.state.cafeName),
                                      nextDay: next(3 + order * 3, every: 28), guestID: cat.id, guestName: cat.name))
                }
            case .neighbour:
                // Dates come from the friendship scrapbook, so the calendar and the visit agree.
                for neighbour in Neighbour.allCases where neighbour.cafeID == cafe.id {
                    for date in neighbour.birthdays {
                        let guest = neighbour.birthdays.count > 1 ? "\(neighbour.id).\(date.name.lowercased())" : neighbour.id
                        list.append(.init(kind: kind, title: theme.fill(theme.title, guest: date.name, cafe: cafe.state.cafeName),
                                          nextDay: neighbour.nextBirthday(date.day, from: day), guestID: guest, guestName: date.name))
                    }
                }
            case .anniversary:
                list.append(.init(kind: kind, title: theme.fill(theme.title, guest: nil, cafe: cafe.state.cafeName),
                                  nextDay: next((cafe.openingDay ?? 1) + 28, every: 28), guestID: cafe.id))
            default:
                let date: Int? = if let wanted = theme.season { wanted == season ? day : nil }
                    else if let wanted = theme.weather { weather?.kind == wanted ? day : nil }
                    else if let rule = theme.schedule { next(rule.first, every: rule.every) }
                    else { nil }
                list.append(.init(kind: kind, title: theme.title, nextDay: date))
            }
        }
        return list.enumerated()
            .sorted { ($0.element.nextDay ?? .max, $0.offset) < ($1.element.nextDay ?? .max, $1.offset) }
            .map(\.element)
    }

    /// Plan a gathering for this café on any day in the next four weeks. Costs nothing.
    mutating func book(_ id: String, day: Int, recipeID: String?, decorations: Bool) -> String? {
        guard phase == .preparation else { return "Plan gatherings before opening." }
        let index = activeIndex
        let cafe = locations[index]
        if let current = cafe.booking, !current.hosted { return "Cancel \(current.title) first." }
        guard let invite = invitations(season: nil).first(where: { $0.id == id }) else {
            return "That invitation isn't in the calendar."
        }
        guard (cafe.state.day...cafe.state.day + 28).contains(day) else { return "Choose a café day in the next four weeks." }
        if let recipeID, !invite.kind.specials(in: cafe.state).contains(where: { $0.id == recipeID }) {
            return "Choose an enabled recipe for the special, or keep the usual menu."
        }
        locations[index].booking = CelebrationBooking(id: invite.id, kind: invite.kind, title: invite.title, guestName: invite.guestName,
                                                      day: day, recipeID: recipeID, decorations: decorations)
        locations[index].state.note(day == cafe.state.day ? "Today: \(invite.title). Everything is ready whenever you open."
                                                          : "\(invite.title) is planned for day \(day).")
        return nil
    }

    mutating func cancelBooking() -> String? {
        guard phase == .preparation else { return "Change plans before opening." }
        guard let plan = locations[activeIndex].booking, !plan.hosted else { return nil }
        locations[activeIndex].booking = nil
        locations[activeIndex].state.note("\(plan.title) is off for now. It can be planned again any day.")
        return nil
    }

    /// Morning notices. Only a successful next-day action calls this, so nothing runs while away.
    mutating func prepareCelebrations(season: CafeSeason) {
        for i in locations.indices {
            if locations[i].booking?.hosted == true { locations[i].booking = nil }
            let day = locations[i].state.day
            if let plan = locations[i].booking {
                if plan.day < day { locations[i].state.note("\(plan.title) is still planned. It will happen on the next day this café opens.") }
                else if plan.day == day { locations[i].state.note("Today: \(plan.title). Everything is ready whenever you open.") }
                else if plan.day == day + 1 { locations[i].state.note("Tomorrow: \(plan.title). Change plans in Calendar any time before opening.") }
            } else if let soon = invitations(season: season, at: i).first(where: { invite in
                guard let date = invite.nextDay, invite.theme.season == nil else { return false }
                return date == day + 1 || (date == day && invite.theme.weather != nil)
            }) {
                let when = soon.nextDay == day ? "Today" : "Tomorrow"
                locations[i].state.note("\(when): \(soon.title). Plan it in Calendar if you like, or let it pass. There's always another.")
            }
        }
    }
}

extension CafeLocation {
    /// A planned gathering that falls today, or was missed on a quiet day and is still waiting.
    var plannedToday: CelebrationBooking? {
        guard let booking, booking.day <= state.day else { return nil }
        return booking
    }
    var decorationsUp: CelebrationBooking? { plannedToday.flatMap { $0.decorations ? $0 : nil } }
    var celebratedToday: CelebrationCard? {
        guard let booking, booking.hosted else { return nil }
        return keepsakes?.first { $0.id == booking.id }
    }

    /// Runs only on an operating café's shared clock. A quiet day leaves the plan waiting.
    mutating func celebrate(in game: inout GameState) {
        guard var plan = booking, !plan.hosted, plan.day <= game.day else { return }
        let theme = plan.kind.theme
        if game.tick == theme.orderTick {
            if let id = plan.recipeID {
                for _ in 0..<theme.portions {
                    if let item = game.serveOptionalOrder([id]) { plan.served.append(item.name) }
                }
            }
            game.note(plan.served.first.map { "\(plan.title): the guests have arrived. \(plan.served.count) × \(theme.special($0))." }
                      ?? "\(plan.title): the guests have arrived and settled in.")
            booking = plan
        }
        guard game.phase == .review else { return }
        plan.hosted = true
        booking = plan
        var album = keepsakes ?? []
        let times = (album.first { $0.id == plan.id }?.times ?? 0) + 1
        var story = theme.story(times, guest: plan.guestName, cafe: game.cafeName)
        if let name = plan.served.first { story += " \(plan.served.count) × \(theme.special(name)) went round the table." }
        var card = CelebrationCard(id: plan.id, kind: plan.kind, title: plan.title, day: game.day, story: story, times: times)
        // One keepsake per kind of gathering in each café. Replays add stories, never more rewards.
        if !album.contains(where: { $0.kind == plan.kind }), let gift = theme.keepsake {
            game.owned[gift, default: 0] += 1
            card.gift = Furniture.find(gift).name
        }
        album.removeAll { $0.id == plan.id }
        album.insert(card, at: 0)
        keepsakes = album
        game.note("\(card.title) · \(story)" + (card.gift.map { " A keepsake \($0.lowercased()) is waiting in your owned décor." } ?? ""))
    }
}
