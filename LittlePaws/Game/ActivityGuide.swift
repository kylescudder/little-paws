import SwiftUI

extension Furniture {
    var activityHint: String? {
        switch id {
        case "bookshelf": "Book club · add two free chairs next to the shelf, even diagonally."
        case "game-table": "Board games · add two free chairs on neighbouring tiles."
        case "fireplace": "Fireside chat · add two free chairs by the hearth."
        case "piano": "A visiting pianist plays during service. The bench comes with the piano."
        case "record-player": "A guest will put on a record and sway along."
        case "cat-bed": "Choose paid rest in Cats. Each resting friend can curl up in one bed."
        case "pastry-case": "A browser may order a pastry or dessert from your menu."
        case "noticeboard": "Pin a daily request on the back wall. Offer the dish at a fair price with stock to spare."
        case "window-counter": "Choose a marked window. A guest watches the drops on rainy days."
        case "garden-table": "Two outdoor seats under a parasol. Choose either spot beside the steps."
        default: nil
        }
    }
}

struct ActivityGuide: View {
    let store: GameStore
    let choose: (Furniture) -> Void
    private let ids = ["piano", "bookshelf", "game-table", "fireplace", "window-counter", "pastry-case",
                       "record-player", "noticeboard", "garden-table", "cat-bed"]

    var body: some View {
        let game = store.game
        let groups = game.activities(weather: store.weather.kind)
        VStack(alignment: .leading, spacing: 8) {
            Text("Around the café").font(.system(size: 17, weight: .bold, design: .serif))
            Text("Leave a path from the door. Readers take their nooks first. Other groups choose free chairs from the back left, one group of each kind.")
                .font(.system(size: 11, design: .rounded))
            ForEach(ids, id: \.self) { id in
                let item = Furniture.find(id)
                Button { choose(item) } label: {
                    HStack(spacing: 8) {
                        FurniturePortrait(item: item, look: store.look(for: id)).frame(width: 48, height: 54)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.name).font(.system(size: 13, weight: .bold, design: .serif))
                            Text(item.activityHint ?? "").font(.system(size: 11, design: .rounded))
                            if let status = status(id, groups) {
                                Text(status).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Color.moss)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right").font(.caption2)
                    }.multilineTextAlignment(.leading).padding(8)
                        .background(Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 8))
                }.buttonStyle(.plain).accessibilityIdentifier("idea-\(id)")
            }
        }
    }

    private func status(_ id: String, _ groups: [FurnitureActivity]) -> String? {
        let game = store.game
        guard game.furniture.contains(where: { $0.furnitureID == id }) else { return nil }
        if id == "garden-table" { return "Outdoor dining · \(game.furniture.filter { $0.furnitureID == id }.count * 2) seats" }
        if id == "window-counter" && store.weather.kind != .rain { return "Waiting for rain" }
        if id == "cat-bed" && !game.staff.contains(where: \.resting) { return "No one on paid rest" }
        guard let group = groups.first(where: { $0.host.furnitureID == id }) else { return "Check chairs and access" }
        if id == "noticeboard", let request = game.boardRequest {
            return game.report.requestServed.map { "Delivered · \($0)" } ?? "Requested · \(request.name)"
        }
        if id == "pastry-case", let name = game.report.pastrySold { return "Chosen · \(name)" }
        let active = group.isActive(in: game, operating: store.location.operating)
        return (active ? "Now · " : "Ready · ") + group.kind.rawValue
    }
}

extension ServicePlan {
    func activityDescription(_ game: GameState, operating: Bool) -> String {
        var descriptions = activities.compactMap { group -> String? in
            let active = group.isActive(in: game, operating: operating)
            guard game.phase == .preparation || operating else { return nil }
            var name = group.kind.rawValue
            if let cat = group.sleeper { name += " for \(cat.name)" }
            if group.kind == .request, let request = game.boardRequest {
                name += game.report.requestServed.map { " delivered · \($0)" } ?? " · \(request.name)"
            }
            return (active ? "Now " : "Ready for ") + name
        }
        if game.furniture.contains(where: { $0.furnitureID == "garden-table" }) { descriptions.append("Outdoor dining") }
        return descriptions.isEmpty ? "" : ", " + descriptions.joined(separator: ", ")
    }
}

/// Brief confirmation after placement. All instructions remain available under Ideas.
struct ActivityFeedback: View {
    let store: GameStore
    @State private var feedback: String?
    var body: some View {
        VStack {
            if let feedback, store.game.phase == .preparation, store.message == nil {
                Text(feedback).font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.ink).multilineTextAlignment(.center)
                    .padding(9).floatingPaper(radius: 10).accessibilityIdentifier("activityFeedback")
            }
        }
        .allowsHitTesting(false)
        .onChange(of: store.game.furniture.count) { old, new in
            guard new == old + 1, let piece = store.game.furniture.last else { feedback = nil; return }
            let game = store.game
            let groups = game.activities(weather: store.weather.kind)
            if let group = groups.first(where: { $0.id == piece.id || $0.places.contains(where: { $0.id == piece.id }) }) {
                if group.kind == .request, let request = game.boardRequest {
                    feedback = "Today’s request · \(request.name)"
                } else { feedback = "Ready for service · \(group.kind.rawValue)" }
            } else if piece.furnitureID == "garden-table" {
                feedback = "Outdoor dining · two seats under the parasol"
            } else if piece.furnitureID == "window-counter" && store.weather.kind != .rain {
                feedback = "A window seat for the next rainy day"
            } else if piece.furnitureID == "cat-bed" {
                feedback = "Set a friend to paid rest in Cats to use this bed."
            } else if piece.item.activityHint != nil {
                if groups.contains(where: { $0.host.furnitureID == piece.furnitureID }) {
                    feedback = "Another group already has a spot today."
                } else if ["bookshelf", "game-table", "fireplace"].contains(piece.furnitureID) {
                    feedback = "Leave a path and add two free chairs beside the \(piece.item.name.lowercased())."
                } else { feedback = "Leave a clear path from the door." }
            } else { feedback = nil }
        }
        .task(id: feedback) {
            guard feedback != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { feedback = nil }
        }
    }
}
