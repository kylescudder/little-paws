import Foundation

/// Long-term stamps that read progress owned elsewhere: the shared clock, the welcome book,
/// room squares, the recipe book's mastery, the friendship scrapbook, calendar keepsakes,
/// cat bonds and the village. The book records only the day each stamp was earned; it never
/// keeps its own counters, so nothing here can drift from the systems that own the progress.
/// Add a stamp by appending to `all` with a new stable ID.
struct Achievement: Identifiable, Sendable {
    enum Chapter: String, CaseIterable, Sendable {
        case cafe = "Café life", kitchen = "Kitchen", friends = "Friends", village = "Village"
        var symbol: String {
            switch self {
            case .cafe: "cup.and.saucer"
            case .kitchen: "frying.pan"
            case .friends: "heart"
            case .village: "map"
            }
        }
    }
    let id: String
    let chapter: Chapter
    let title: String
    let detail: String
    /// Furniture ID added to the visited café's owned décor, once, with the stamp.
    let gift: String?
    let progress: @Sendable (Neighborhood) -> (done: Int, goal: Int)

    func isComplete(in world: Neighborhood) -> Bool {
        let value = progress(world)
        return value.done >= value.goal
    }

    static let all: [Achievement] = [
        .init(id: "days.10", chapter: .cafe, title: "Ten mornings", detail: "Open the shutters on day 10.", gift: nil) {
            (min(10, $0.villageDay), 10)
        },
        .init(id: "days.30", chapter: .cafe, title: "A month of mornings", detail: "Reach day 30.", gift: "round-rug") {
            (min(30, $0.villageDay), 30)
        },
        .init(id: "days.100", chapter: .cafe, title: "A hundred mornings", detail: "Reach day 100.", gift: "wall-clock") {
            (min(100, $0.villageDay), 100)
        },
        .init(id: "cats.all", chapter: .cafe, title: "A full welcome book", detail: "Welcome all eight cats.", gift: "armchair") {
            world in
            let ids = world.welcomedCatIDs
            return (CatStaff.candidates.filter { ids.contains($0.id) }.count, CatStaff.candidates.count)
        },
        .init(id: "rooms.grow", chapter: .cafe, title: "Room to grow", detail: "Add a square to any café.", gift: nil) {
            (min(1, $0.locations.reduce(0) { $0 + $1.state.expansionCount }), 1)
        },
        .init(id: "goodwill.250", chapter: .cafe, title: "Known on every street", detail: "Build 250 neighbourhood goodwill.", gift: nil) {
            (min(250, $0.goodwill), 250)
        },
        .init(id: "recipes.all", chapter: .kitchen, title: "A full menu", detail: "Discover every recipe in the book.", gift: nil) {
            ($0.recipeMastery.count, Recipe.all.count)
        },
        .init(id: "mastery.one", chapter: .kitchen, title: "Practised paws", detail: "Master any recipe.", gift: nil) {
            (min(1, $0.recipeMastery.values.filter { $0 == .mastered }.count), 1)
        },
        .init(id: "mastery.three", chapter: .kitchen, title: "Head baker", detail: "Master three recipes.", gift: "pastry-case") {
            (min(3, $0.recipeMastery.values.filter { $0 == .mastered }.count), 3)
        },
        .init(id: "friends.all", chapter: .friends, title: "Familiar faces", detail: "Meet every neighbour in the scrapbook.", gift: nil) {
            world in (Neighbour.allCases.filter { world.scrapbookPage(for: $0).visits > 0 }.count, Neighbour.allCases.count)
        },
        .init(id: "friends.story", chapter: .friends, title: "A story finished", detail: "See a neighbour’s story through to the end.", gift: nil) {
            world in (min(1, Neighbour.allCases.filter { world.scrapbookPage(for: $0).finished }.count), 1)
        },
        .init(id: "keepsakes.3", chapter: .friends, title: "Party season", detail: "Host three different gatherings.", gift: nil) {
            (min(3, $0.locations.reduce(0) { $0 + ($1.keepsakes?.count ?? 0) }), 3)
        },
        .init(id: "bonds.story", chapter: .friends, title: "Heard a cat’s tale", detail: "Learn a cat’s special story during cat time.", gift: nil) {
            (min(1, $0.locations.flatMap(\.state.staff).filter { $0.story != nil }.count), 1)
        },
        .init(id: "village.library", chapter: .village, title: "Books on shelves", detail: "Restore the library.", gift: nil) {
            ($0.restoredDay(.library) == nil ? 0 : 1, 1)
        },
        .init(id: "village.garden", chapter: .village, title: "Green fingers", detail: "Restore the community garden.", gift: nil) {
            ($0.restoredDay(.garden) == nil ? 0 : 1, 1)
        },
        .init(id: "village.park", chapter: .village, title: "Sunday picnics", detail: "Restore Willow Park.", gift: nil) {
            ($0.restoredDay(.park) == nil ? 0 : 1, 1)
        },
        .init(id: "village.square", chapter: .village, title: "The bell rings", detail: "Restore the village square.", gift: nil) {
            ($0.restoredDay(.square) == nil ? 0 : 1, 1)
        },
        .init(id: "village.all", chapter: .village, title: "A village reborn", detail: "Restore all four places.", gift: "bunting") {
            ($0.restoredPlaces.count, VillagePlace.allCases.count)
        },
        .init(id: "post.all", chapter: .village, title: "Pen pals", detail: "Receive a letter from every rare visitor.", gift: "gallery-trio") {
            world in (VillagePlace.allCases.filter { world.visitorMet($0) }.count, VillagePlace.allCases.count)
        }
    ]
}

extension Neighborhood {
    /// The neighbour's page in the café they visit, or an empty page before it opens.
    func scrapbookPage(for guest: Neighbour) -> FriendshipPage {
        locations.first { $0.id == guest.cafeID }?.page(for: guest) ?? FriendshipPage()
    }
    func stampDay(_ achievement: Achievement) -> Int? { village?.stamps[achievement.id] }
    var stampCount: Int { village?.stamps.count ?? 0 }
    /// Stamps earned on the current café day, for the evening report.
    var stampsToday: [Achievement] { Achievement.all.filter { village?.stamps[$0.id] == villageDay } }
}
