import Foundation

/// Community projects on the neighbourhood map. Raw values are save keys.
enum VillagePlace: String, CaseIterable, Identifiable, Sendable {
    case library, garden, park, square
    var id: String { rawValue }
    var name: String {
        switch self {
        case .library: "Lantern Library"
        case .garden: "Community garden"
        case .park: "Willow Park"
        case .square: "Village square"
        }
    }
    var symbol: String {
        switch self {
        case .library: "books.vertical"
        case .garden: "leaf"
        case .park: "tree"
        case .square: "bell"
        }
    }
    /// Paid once from the shared purse. Prices climb so later projects use real surplus.
    var cost: Int {
        switch self {
        case .library: 500
        case .garden: 900
        case .park: 1400
        case .square: 2000
        }
    }
    /// Neighbourhood goodwill needed before the neighbours ask for help.
    var goodwill: Int {
        switch self {
        case .library: 40
        case .garden: 120
        case .park: 250
        case .square: 400
        }
    }
}

/// Map, project, collection and achievement records. Every field is keyed by a stable
/// content ID so the save stays independent of presentation and catalogue order.
/// Missing in saves from before the village; fields added later decode as empty.
struct VillageRecords: Codable, Equatable, Sendable {
    /// Project → café day it was restored.
    var restored: [String: Int] = [:]
    /// Project → café that paid for it, for the newspaper.
    var sponsors: [String: String] = [:]
    /// Mail ID → café day it arrived. Postcards, visitor letters and thank-you cards.
    var postmarks: [String: Int] = [:]
    /// Achievement ID → café day the stamp was earned. Each stamp, and its gift, is one-time.
    var stamps: [String: Int] = [:]
    /// Project → number of café days the player has visited it.
    var outings: [String: Int] = [:]
    /// Project → most recent café day it was visited, so a day counts once.
    var lastOuting: [String: Int] = [:]
    /// Mail the player has opened. Unopened letters show a small seal.
    var opened: Set<String> = []

    init() {}
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        restored = try c.decodeIfPresent([String: Int].self, forKey: .restored) ?? [:]
        sponsors = try c.decodeIfPresent([String: String].self, forKey: .sponsors) ?? [:]
        postmarks = try c.decodeIfPresent([String: Int].self, forKey: .postmarks) ?? [:]
        stamps = try c.decodeIfPresent([String: Int].self, forKey: .stamps) ?? [:]
        outings = try c.decodeIfPresent([String: Int].self, forKey: .outings) ?? [:]
        lastOuting = try c.decodeIfPresent([String: Int].self, forKey: .lastOuting) ?? [:]
        opened = try c.decodeIfPresent(Set<String>.self, forKey: .opened) ?? []
    }
}

extension Neighborhood {
    var villageRecords: VillageRecords { village ?? VillageRecords() }
    /// The shared clock. Every café keeps the same day.
    var villageDay: Int { locations[activeIndex].state.day }
    func restoredDay(_ place: VillagePlace) -> Int? { village?.restored[place.id] }
    var restoredPlaces: [VillagePlace] { VillagePlace.allCases.filter { restoredDay($0) != nil } }
    /// The next project the neighbours are asking about, in map order.
    var nextProject: VillagePlace? { VillagePlace.allCases.first { restoredDay($0) == nil } }

    /// Projects only spend surplus: the purse keeps enough for a day's pay across every café.
    var villageReserve: Int { max(200, locations.reduce(0) { $0 + $1.state.payroll }) }

    func restorationProblem(_ place: VillagePlace) -> String? {
        guard restoredDay(place) == nil else { return "\(place.name) is already restored." }
        guard goodwill >= place.goodwill else { return "The neighbours will ask at \(place.goodwill) goodwill (\(goodwill) so far)." }
        guard phase == .preparation else { return "Plan repairs before opening for the day." }
        let needed = place.cost + villageReserve
        guard coins >= needed else {
            return "Save \(needed - coins) more coins. \(villageReserve) stay in the purse for pay and supplies."
        }
        return nil
    }

    /// Pay for a project once, from the shared purse, recorded as the visited café's investment.
    mutating func restore(_ place: VillagePlace) -> String? {
        if let problem = restorationProblem(place) { return problem }
        let index = activeIndex
        let (total, overflow) = locations[index].state.report.investments.addingReportingOverflow(place.cost)
        guard !overflow, coins - place.cost >= villageReserve else { return "Please try again tomorrow." }
        coins -= place.cost
        locations[index].state.report.investments = total
        var records = villageRecords
        records.restored[place.id] = villageDay
        records.sponsors[place.id] = locations[index].id
        village = records
        locations[index].state.note("\(place.name) is open again! \(place.story.restoredNote) Visit it on the neighbourhood map in Places.")
        recordVillageProgress()
        return nil
    }
}

// MARK: - Visits, rare visitors and post

struct VillageMail: Identifiable, Sendable {
    enum Kind: Sendable { case postcard, letter, thanks }
    let id: String
    let kind: Kind
    let day: Int
    let title: String
    let from: String
    let body: String
    let colour: String
}

extension Neighborhood {
    /// The café day a place's rare visitor arrives, once its postcard has been sent.
    func visitorDay(_ place: VillagePlace) -> Int? {
        guard let sent = village?.postmarks["card." + place.id] else { return nil }
        return sent + place.story.journey
    }

    func visitorMet(_ place: VillagePlace) -> Bool { village?.postmarks["guest." + place.id] != nil }

    /// Visitors wait without a deadline until the player has time to say hello.
    func visitorWaiting(_ place: VillagePlace) -> Bool {
        guard let due = visitorDay(place) else { return false }
        return villageDay >= due && !visitorMet(place)
    }

    func outings(_ place: VillagePlace) -> Int { village?.outings[place.id] ?? 0 }
    func visitedToday(_ place: VillagePlace) -> Bool { village?.lastOuting[place.id] == villageDay }

    /// What the player sees on a visit. Repeat visits rotate through the place's moments.
    func moment(at place: VillagePlace) -> String {
        let moments = place.story.moments
        return moments[max(0, outings(place) - 1) % moments.count]
    }

    /// A visit costs nothing and never moves the clock. The first visit sends a postcard.
    mutating func visitLandmark(_ place: VillagePlace) -> String? {
        guard restoredDay(place) != nil else { return "\(place.name) needs a little care first." }
        var records = villageRecords
        let day = villageDay
        if records.lastOuting[place.id] != day {
            records.lastOuting[place.id] = day
            records.outings[place.id, default: 0] += 1
        }
        if records.postmarks["card." + place.id] == nil {
            records.postmarks["card." + place.id] = day
            locations[activeIndex].state.note("A postcard from \(place.name) is in the post.")
        }
        village = records
        recordVillageProgress()
        return nil
    }

    /// Meet the waiting visitor: a letter for the post and a friendship gift for the café.
    mutating func meetVisitor(_ place: VillagePlace) -> String? {
        guard restoredDay(place) != nil, visitorWaiting(place) else { return "No one is waiting at \(place.name) today." }
        let story = place.story
        var records = villageRecords
        records.postmarks["guest." + place.id] = villageDay
        village = records
        let index = activeIndex
        locations[index].state.owned[story.gift, default: 0] += 1
        let piece = Furniture.find(story.gift).name.lowercased()
        locations[index].state.note("\(story.visitor) left a letter and a \(piece) as a friendship gift. Find it in your owned décor.")
        recordVillageProgress()
        return nil
    }

    mutating func openMail(_ id: String) {
        guard village?.postmarks[id] != nil, village?.opened.contains(id) == false else { return }
        village?.opened.insert(id)
    }

    var unreadMail: Int { mail.filter { village?.opened.contains($0.id) != true }.count }

    var mail: [VillageMail] {
        let postmarks = village?.postmarks ?? [:]
        var letters: [VillageMail] = []
        for place in VillagePlace.allCases {
            let story = place.story
            if let day = postmarks["card." + place.id] {
                letters.append(.init(id: "card." + place.id, kind: .postcard, day: day, title: place.name,
                                     from: "Greetings from \(place.name)", body: story.postcard, colour: story.colour))
            }
            if let day = postmarks["guest." + place.id] {
                letters.append(.init(id: "guest." + place.id, kind: .letter, day: day, title: story.visitor,
                                     from: "A letter from \(story.visitor)", body: story.letter, colour: story.colour))
            }
        }
        for card in VillageThanks.all {
            if let day = postmarks["thanks." + card.milestone] {
                letters.append(.init(id: "thanks." + card.milestone, kind: .thanks, day: day, title: card.title,
                                     from: "The neighbours", body: card.body, colour: "C98A5B"))
            }
        }
        return letters.sorted { ($0.day, $0.id) > ($1.day, $1.id) }
    }

    /// Record one-time stamps, gifts and thank-you cards from real progress. Idempotent:
    /// called at closing, after village actions and when a save loads, so older saves
    /// collect what they have already earned exactly once.
    @discardableResult
    mutating func recordVillageProgress() -> [Achievement] {
        var records = villageRecords
        let day = villageDay
        for id in milestones where records.postmarks["thanks." + id] == nil && VillageThanks.all.contains(where: { $0.milestone == id }) {
            records.postmarks["thanks." + id] = day
        }
        if records != villageRecords { village = records }
        var earned: [Achievement] = []
        for achievement in Achievement.all where records.stamps[achievement.id] == nil && achievement.isComplete(in: self) {
            records.stamps[achievement.id] = day
            earned.append(achievement)
        }
        guard !earned.isEmpty else { return [] }
        village = records
        let index = activeIndex
        // Stamps are announced on the evening report and the map link rather than in the
        // 30-entry journal, which stays for the café's own stories.
        for gift in earned.compactMap(\.gift) { locations[index].state.owned[gift, default: 0] += 1 }
        return earned
    }
}
