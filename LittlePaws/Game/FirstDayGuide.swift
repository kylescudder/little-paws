import SwiftUI

struct FirstDayGuide: Codable, Sendable {
    enum Topic: String, CaseIterable, Codable, Sendable {
        case menu, pantry, cats, decor

        var panel: GamePanel {
            switch self {
            case .menu: .menu
            case .pantry: .pantry
            case .cats: .team
            case .decor: .decorate
            }
        }
    }

    enum ServiceLesson: String, Codable, Sendable { case pause, speed, done }
    var visited: Set<Topic> = []
    var serviceLesson = ServiceLesson.pause

    func serviceTip(paused: Bool) -> TutorialTip? {
        if serviceLesson == .done { return nil }
        if paused {
            return TutorialTip("Time for a breather", "While we’re paused, you can check the pantry without missing a guest.", .resume)
        }
        if serviceLesson == .pause {
            return TutorialTip("We’re open!", "We’ll serve the guests and use ingredients as we go. Try stopping the clock.", .pause)
        }
        return TutorialTip("Set the pace", "The speed button cycles through 1×, 2× and 4×. Pick a pace you like.", .speed)
    }

    func preparationTip(game: GameState, panel: GamePanel?) -> TutorialTip {
        if game.staff.allSatisfy(\.resting) {
            return TutorialTip("Who’s on duty?", "We need at least one cat working to open the café.",
                               panel == .team ? .instruction("Turn off Paid rest for one cat") : .panel(.team))
        }
        if !game.menu.contains(where: \.enabled) {
            return TutorialTip("What’s on the menu?", "We need at least one treat to serve our guests.",
                               panel == .menu ? .instruction("Switch on a recipe") : .panel(.menu))
        }

        let next = Topic.allCases.first { !visited.contains($0) }
        let target = next.map { TutorialTip.Target.panel($0.panel) } ?? .open
        switch panel {
        case .menu:
            return TutorialTip("Today’s treats", "Check how many portions are ready. Lattes and buns share the same oat milk.", target)
        case .pantry:
            return TutorialTip("Stock the shelves", "Acorn Co-op delivers today. Moss & Meadow brings premium ingredients tomorrow.", target)
        case .team:
            return TutorialTip("Meet your team", "I love making coffee and Freddie loves baking. Keep at least one cat on duty.", target)
        case .decorate:
            return TutorialTip("Make it yours", "Try the paintbrush to restyle a piece for free. You can always change it back.", target)
        default:
            if visited.isEmpty {
                return TutorialTip("Your first morning", "I’m Ollie! Take your time. The clock starts when we open.", target)
            }
            let detail = next == nil ? "We’ll serve the guests. You can pause whenever you like." :
                "The clock is still stopped. Let’s finish getting ready."
            return TutorialTip("Before we open", detail, target)
        }
    }
}

struct TutorialTip {
    enum Target: Equatable {
        case panel(GamePanel), open, pause, resume, speed, instruction(String)
    }

    let title: String
    let detail: String
    let target: Target
    var action: String {
        switch target {
        case .panel(let panel): "Tap \(panel.rawValue)"
        case .open: "Tap Open café"
        case .pause: "Tap pause"
        case .resume: "Tap play to resume"
        case .speed: "Tap 1× to speed up"
        case .instruction(let text): text
        }
    }

    init(_ title: String, _ detail: String, _ target: Target) {
        self.title = title
        self.detail = detail
        self.target = target
    }
}

struct FirstDayCard: View {
    let tip: TutorialTip
    let skip: () -> Void

    var body: some View {
        HStack(spacing: 9) {
            CatPortrait(cat: CatStaff.candidates[0])
                .frame(width: 42, height: 42).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(tip.title).font(.system(size: 15, weight: .bold, design: .serif))
                Text(tip.detail)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                Text(tip.action)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "426957"))
                    .accessibilityIdentifier("tutorialAction")
            }
            Spacer(minLength: 0)
            Button("Skip", action: skip)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityLabel("Skip tutorial")
        }
        .padding(10).floatingPaper(radius: 14)
    }
}

extension View {
    func tutorialHighlight(_ active: Bool) -> some View {
        overlay {
            if active {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color(hex: "426957"), lineWidth: 2.5)
                    .background(Color(hex: "93AD79").opacity(0.22), in: RoundedRectangle(cornerRadius: 10))
                    .allowsHitTesting(false)
            }
        }
    }
}
