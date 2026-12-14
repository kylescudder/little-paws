import Foundation

/// The raw values are save keys. Keep player-facing names separate.
enum CatActivity: String, Codable, Sendable {
    case pet, quiet, salmon, chicken, ribbon, ball, bell, talent

    var label: String {
        switch self {
        case .pet: "Pet"
        case .quiet: "Sit quietly"
        case .salmon: "Salmon"
        case .chicken: "Chicken"
        case .ribbon: "Ribbon"
        case .ball: "Felt ball"
        case .bell: "Jingle bell"
        case .talent: "Special talent"
        }
    }
}

struct CatMemory: Codable, Equatable, Sendable {
    let day: Int
    let activity: CatActivity
    let text: String
    let friendID: String?
    let isGuest: Bool
}

/// Recurring fictional dates for the calendar. No wall-clock progression.
struct CatBirthday: Sendable {
    let month: Int
    let day: Int
    var label: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_GB")
        return "\(day) \(calendar.monthSymbols[month - 1])"
    }
}

struct CatProfile: Sendable {
    let birthday: CatBirthday?
    let treat: CatActivity
    let toy: CatActivity
    let pass: CatActivity
    let pet: String
    let quiet: String
    let favourite: String
    let story: String
    let talent: String
}

extension CatStaff {
    var birthday: CatBirthday? { profile.birthday }

    var profile: CatProfile {
        switch appearance {
        case .ollie:
            .init(birthday: .init(month: 3, day: 16), treat: .salmon, toy: .ribbon, pass: .bell,
                  pet: "Ollie leans into your palm, then rests one paw on your wrist.",
                  quiet: "Ollie saves you the sunny seat. A little paw keeps the cushion warm.",
                  favourite: "Ollie brings it to the window to enjoy beside you.",
                  story: "On a wet opening morning, Ollie found one square of sun. Each time it moved, he nudged the chair along. By noon it was waiting beside you.",
                  talent: "Save a sunny seat")
        case .freddie:
            .init(birthday: .init(month: 11, day: 8), treat: .chicken, toy: .ball, pass: .bell,
                  pet: "Freddie purrs halfway through a yawn. The other half can wait.",
                  quiet: "Freddie naps beside the mixing bowl. A whisk ticks softly against the rim.",
                  favourite: "Freddie opens both eyes for this. A rare occasion!",
                  story: "The first loaf took two naps to rise. Freddie slept through the timer, but woke at the little crackle of the crust. Now the bowl has a pillow beside it.",
                  talent: "Purr a lullaby")
        case .eddie:
            .init(birthday: .init(month: 6, day: 21), treat: .chicken, toy: .bell, pass: .ribbon,
                  pet: "Eddie pops up to meet your hand with a little high five.",
                  quiet: "Eddie waves to a sparrow on the sill. It hops closer.",
                  favourite: "Eddie does a joyful little skip all the way back to you.",
                  story: "Eddie practised waving in the dark window before opening. One morning the reflection waved back a beat late. A new neighbour had arrived early.",
                  talent: "Teach a high five")
        case .echo:
            .init(birthday: .init(month: 1, day: 12), treat: .salmon, toy: .ball, pass: .chicken,
                  pet: "Echo taps twice on your sleeve. The usual two scratches, please.",
                  quiet: "Echo turns your favourite cup so the handle is just where you like it.",
                  favourite: "Echo taps twice. You remembered the usual too.",
                  story: "Echo drew tiny pictures of the neighbours on the backs of coasters. A sprig of mint for one, a curl of steam for another. Yours has two paw prints.",
                  talent: "Remember the usual")
        case .snips:
            .init(birthday: .init(month: 10, day: 4), treat: .chicken, toy: .ribbon, pass: .ball,
                  pet: "Snips sniffs each fingertip before choosing one for a chin rub.",
                  quiet: "Snips lifts a biscuit tin lid just far enough for one curious eye.",
                  favourite: "Snips inspects it from every angle, then pulls it close.",
                  story: "One biscuit tin rattled even when it was empty. Snips found a little brass key under the lining. It still fits the tiny drawer in the counter.",
                  talent: "Open a mystery tin")
        case .duffy:
            .init(birthday: .init(month: 8, day: 19), treat: .salmon, toy: .bell, pass: .chicken,
                  pet: "Duffy nuzzles your hand and checks the other one for crumbs.",
                  quiet: "Duffy lines up two little treats, then slides the bigger one over.",
                  favourite: "Duffy spins once in delight. Even the whiskers are smiling.",
                  story: "Duffy used to keep the last snack for the walk home. Then a friend walked along too. Now there are always two in the little paper bag.",
                  talent: "Split a snack")
        case .charlie:
            .init(birthday: .init(month: 12, day: 5), treat: .chicken, toy: .ball, pass: .salmon,
                  pet: "Charlie kneads your sleeve into a very small blanket.",
                  quiet: "Charlie tests the folds of a patchwork quilt and settles in the softest one.",
                  favourite: "Charlie tucks it into the best fold of the quilt.",
                  story: "A patch of old apron, a square of gingham, one very soft sock. Charlie chose every piece of the café quilt. There’s room for one more patch.",
                  talent: "Make a blanket fort")
        case .sal:
            .init(birthday: .init(month: 4, day: 27), treat: .salmon, toy: .ribbon, pass: .ball,
                  pet: "Sal gives you a slow blink and waits for one back.",
                  quiet: "Sal holds the page while you finish the last few lines.",
                  favourite: "Sal pads right over and settles in for a long visit.",
                  story: "A shy reader once spent an hour on the very first page. Sal sat alongside until they found their voice. They finished the whole story aloud.",
                  talent: "Read together")
        case nil:
            .init(birthday: nil, treat: .salmon, toy: .ball, pass: .bell,
                  pet: "\(name) settles close for a scratch behind the ears.",
                  quiet: "\(name) keeps you company by the window.",
                  favourite: "\(name) purrs and nudges your hand.",
                  story: "\(name) knows the sound of the very first café door. Wherever the team goes, that familiar sound means home.",
                  talent: "Share a window seat")
        }
    }

    var friendIDs: Set<String> { Set((memories ?? []).compactMap(\.friendID)) }

    var favouriteMoments: Set<CatActivity> {
        Set((memories ?? []).map(\.activity)).subtracting([profile.pass, .talent])
    }

    var story: String? { favouriteMoments.count >= 2 ? profile.story : nil }

    // Keep one first encounter per activity, and one in each direction for a pair.
    fileprivate mutating func remember(_ moment: CatMemory) {
        guard memories?.contains(where: {
            $0.activity == moment.activity && $0.friendID == moment.friendID && $0.isGuest == moment.isGuest
        }) != true else { return }
        memories = (memories ?? []) + [moment]
    }

    fileprivate func reaction(to activity: CatActivity, guest: String) -> String {
        let details = profile
        switch activity {
        case .pet: return details.pet
        case .quiet: return details.quiet
        case .talent:
            switch appearance {
            case .ollie: return "Ollie pats the sunny cushion. The warmest spot is for \(guest)."
            case .freddie: return "Freddie purrs a lullaby for \(guest). Even the mixing bowl hums along."
            case .eddie: return "Eddie teaches \(guest) the café high five. Up high, down low!"
            case .echo: return "Echo slides the usual across to \(guest), right down to the favourite saucer."
            case .snips: return "Snips opens the mystery tin for \(guest). A tiny brass key glints inside."
            case .duffy: return "Duffy divides a snack and saves the bigger half for \(guest)."
            case .charlie: return "Charlie lifts the corner of a blanket fort. Plenty of space for \(guest)."
            case .sal: return "Sal reads aloud to \(guest), with a different voice for every mouse."
            case nil: return "\(name) makes room by the window for \(guest)."
            }
        case details.pass: return "\(name) politely passes on the \(activity.label.lowercased()) and stays close for company."
        case details.treat, details.toy: return "A favourite! \(details.favourite)"
        case .salmon, .chicken: return "\(name) takes a tiny nibble, then licks both whiskers."
        case .ball, .ribbon, .bell: return "\(name) pats the \(activity.label.lowercased()) back to you."
        }
    }
}

extension GameState {
    mutating func spendTime(with id: String, doing activity: CatActivity, inviting friendID: String? = nil) -> CatMemory? {
        guard phase == .preparation, let i = staff.firstIndex(where: { $0.id == id }) else { return nil }
        if activity == .talent, staff[i].story == nil { return nil }
        let friend = staff.firstIndex { $0.id == friendID }
        if friendID != nil, activity != .talent || friend == nil || friend == i { return nil }
        let text = staff[i].reaction(to: activity, guest: friend.map { staff[$0].name } ?? "you")
        let moment = CatMemory(day: day, activity: activity, text: text, friendID: friendID, isGuest: false)
        staff[i].remember(moment)
        if let friend {
            staff[friend].remember(.init(day: day, activity: activity, text: text, friendID: id, isGuest: true))
        }
        return moment
    }
}
