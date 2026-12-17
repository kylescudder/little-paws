import SwiftUI

/// Three independent neighbourhoods and a creative sandbox. Slot 1 is the original save, so
/// existing players find their café here and on Continue. Replacing a slot always asks first.
struct SaveSlotsView: View {
    let store: GameStore
    let enter: () -> Void
    let back: () -> Void
    @State private var recovery: SaveSlot?
    @State private var replacing: SaveSlot?

    private struct Summary {
        var started: Bool
        var broken: Bool
        var recoverable: Bool
        var name: String
        var day: Int
    }
    private func summary(_ slot: SaveSlot) -> Summary {
        let contents = try? store.library.read(slot)
        let broken = contents == nil
        let game = contents?.0.activeGame
        return Summary(started: contents?.1 != nil, broken: broken, recoverable: broken && store.library.canRestore(slot),
                       name: game?.cafeName ?? "", day: game?.day ?? 1)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Save slots").font(.system(size: 22, weight: .bold, design: .serif))
                Spacer()
                Button("Back to menu", action: back).buttonStyle(CozyButtonStyle())
            }
            HStack(alignment: .top, spacing: 9) {
                ForEach(SaveSlot.allCases, id: \.self) { slot in card(slot, summary(slot)) }
            }
            Text(store.message ?? "Each café saves separately on this device. The sandbox has unlimited coins and never changes Continue.")
                .font(.system(size: 12, weight: .medium, design: .rounded)).multilineTextAlignment(.center)
                .accessibilityIdentifier("slotsMessage")
        }
        .padding(16).foregroundStyle(Color.ink).floatingPaper(radius: 16)
        .alert("Recover the previous save?", isPresented: Binding(get: { recovery != nil }, set: { if !$0 { recovery = nil } }), presenting: recovery) { slot in
            Button("Cancel", role: .cancel) {}
            Button("Restore") { if store.selectSlot(slot, restore: true) { enter() } }
        } message: { slot in
            Text("\(slot.title) will return to its last backup. The damaged file is kept separately.")
        }
        .alert("Start \(replacing?.title ?? "") over?", isPresented: Binding(get: { replacing != nil }, set: { if !$0 { replacing = nil } }), presenting: replacing) { slot in
            Button("Cancel", role: .cancel) {}
            Button("Start over", role: .destructive) { if store.startOver(slot) { enter() } }
        } message: { slot in
            let info = summary(slot)
            Text(info.broken
                 ? "The unreadable save is set aside and \(slot.title) begins a new café. Other slots are not affected."
                 : "\(info.name) (Day \(info.day)) and its photos will be replaced by a new café. Other slots are not affected.")
        }
    }

    private func card(_ slot: SaveSlot, _ info: Summary) -> some View {
        let title = info.broken ? (info.recoverable ? "Recover" : "Unreadable") : info.started ? "Continue" : "Start"
        let isContinue = slot != .sandbox && slot == store.library.lastPlayed
        return VStack(spacing: 6) {
            Image(systemName: slot == .sandbox ? "paintpalette.fill" : "house.fill").font(.title2).foregroundStyle(Color.moss)
            Text(slot.title).font(.system(size: 15, weight: .bold, design: .serif))
            Text(info.broken ? "Save needs attention" : info.started ? info.name : "New café")
            Text(info.started ? "Day \(info.day)" : slot == .sandbox ? "∞ coins" : " ").foregroundStyle(Color.moss)
            Text(isContinue ? "On Continue" : " ").font(.system(size: 10, weight: .semibold, design: .rounded)).foregroundStyle(Color.clay)
            Button(title) {
                if info.recoverable { recovery = slot }
                else if store.selectSlot(slot) { enter() }
            }
            .buttonStyle(CozyButtonStyle(accent: slot == store.slot))
            .disabled(info.broken && !info.recoverable)
            .accessibilityLabel("\(title) \(slot.title)")
            .accessibilityIdentifier("slot-\(slot.rawValue)")
            Button("Start over") { replacing = slot }
                .font(.system(size: 10, weight: .semibold, design: .rounded)).foregroundStyle(Color.moss)
                .frame(minHeight: 30)
                .opacity(info.started || info.broken ? 1 : 0)
                .disabled(!(info.started || info.broken))
                .accessibilityLabel("Start \(slot.title) over")
                .accessibilityIdentifier("startOver-\(slot.rawValue)")
        }
        .font(.system(size: 13, design: .rounded)).lineLimit(1).minimumScaleFactor(0.65)
        .frame(maxWidth: .infinity).padding(.vertical, 10).padding(.horizontal, 4)
        .background(Color(hex: "F4E1BC"), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("slotCard-\(slot.rawValue)")
    }
}
