import SwiftUI

/// The neighbourhood calendar: optional gatherings, planned during preparation, remembered afterwards.
struct CalendarPanel: View {
    @Bindable var store: GameStore
    @State private var selectedID: String?
    @State private var showingAlbum = false
    @State private var special: String?
    @State private var decorations = true
    @State private var onSuggestedDay = false

    private var invitations: [Invitation] { store.neighborhood.invitations(season: store.season) }
    private var selected: Invitation? { invitations.first { $0.id == selectedID } ?? invitations.first }
    private var album: [CelebrationCard] { store.location.keepsakes ?? [] }
    private var today: Int { store.game.day }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gatherings are always optional. Dates are only suggestions: anything here can be hosted on any café day, and nothing expires.")
                .font(.system(size: 11, design: .rounded))
            if let plan = store.location.booking, !plan.hosted { planned(plan) }
            else if store.game.phase == .preparation, let selected { editor(selected) }
            else { Text("Plans can be made in the morning, before the café opens.").font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss) }
            HStack(spacing: 6) {
                tab("Upcoming", id: "upcoming", on: !showingAlbum)
                tab("Keepsakes · \(album.count)", id: "album", on: showingAlbum)
            }
            if showingAlbum { keepsakes } else { upcoming }
        }
        .onChange(of: selected?.id, initial: true) { _, _ in resetChoices() }
    }

    private func tab(_ title: String, id: String, on: Bool) -> some View {
        Button { showingAlbum = id == "album" } label: {
            Text(title).font(.system(size: 11, weight: .bold, design: .rounded)).frame(maxWidth: .infinity).padding(.vertical, 6)
                .foregroundStyle(on ? Color.paper : Color.ink)
                .background(on ? Color.moss : Color(hex: "E8DDBB"), in: RoundedRectangle(cornerRadius: 8))
        }.buttonStyle(.plain).accessibilityIdentifier(id)
    }

    private func resetChoices() {
        special = selected?.kind.suggestedSpecial(in: store.game)
        decorations = true
        onSuggestedDay = false
    }

    private func when(_ invite: Invitation) -> String {
        if let day = invite.nextDay {
            return day == today ? "Today" : "Day \(day) · in \(day - today) \(day - today == 1 ? "day" : "days")"
        }
        if let season = invite.theme.season { return "Any day · best in \(season.rawValue.lowercased())" }
        if invite.theme.weather != nil { return "Next rainy day · or any day" }
        return "Any day"
    }

    private var upcoming: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(invitations) { invite in
                let hosted = album.contains { $0.id == invite.id }
                Button { selectedID = invite.id } label: {
                    HStack(spacing: 8) {
                        Image(systemName: invite.theme.symbol).frame(width: 20).foregroundStyle(Color.moss)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(invite.title).font(.system(size: 12, weight: .bold, design: .serif))
                            Text(when(invite)).font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
                        }
                        Spacer(minLength: 4)
                        if hosted { Image(systemName: "seal.fill").font(.system(size: 10)).foregroundStyle(Color(hex: "B27C48")).accessibilityLabel("hosted before") }
                    }.padding(6).frame(maxWidth: .infinity, alignment: .leading)
                        .background(selected?.id == invite.id ? Color(hex: "E8DDBB") : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("invite-\(invite.id)")
            }
        }
    }

    private var keepsakes: some View {
        VStack(alignment: .leading, spacing: 8) {
            if album.isEmpty {
                Text("Stories and keepsakes from gatherings here will be kept in this album.").font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
            }
            ForEach(album) { card in
                Button {
                    selectedID = card.id
                    showingAlbum = false
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Label(card.title, systemImage: card.kind.theme.symbol).font(.system(size: 12, weight: .bold, design: .serif))
                        Text("Day \(card.day)" + (card.times > 1 ? " · hosted \(card.times) times" : "")).font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
                        Text(card.story).font(.system(size: 11, design: .rounded)).multilineTextAlignment(.leading)
                        if let gift = card.gift { Text("Keepsake: \(gift)").font(.system(size: 10, weight: .semibold, design: .rounded)).foregroundStyle(Color(hex: "99733E")) }
                    }.padding(8).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: "F6E8C8"), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(hex: "D3BD94")))
                }.buttonStyle(.plain).accessibilityIdentifier("invite-\(card.id)")
            }
        }
    }

    private func planned(_ plan: CelebrationBooking) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(plan.title, systemImage: plan.kind.theme.symbol).font(.system(size: 15, weight: .bold, design: .serif))
            Text(plan.day <= today ? "Today, as soon as you open." : "Planned for day \(plan.day).").font(.system(size: 11, design: .rounded))
            Text(specialName(plan.recipeID).map { "Special: \(plan.kind.theme.special($0))" } ?? "Usual menu").font(.system(size: 11, design: .rounded))
            Text(plan.decorations ? "Party garlands for the day" : "No extra decorations").font(.system(size: 11, design: .rounded))
            if store.game.phase == .preparation {
                Button("Cancel plans") { store.manage { $0.cancelBooking() } }
                    .buttonStyle(CozyButtonStyle()).accessibilityIdentifier("cancelBooking")
            }
        }.padding(10).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: "E8DDBB"), in: RoundedRectangle(cornerRadius: 10))
    }

    private func specialName(_ id: String?) -> String? {
        id.flatMap { id in store.game.menu.first { $0.id == id }?.name }
    }

    private func editor(_ invite: Invitation) -> some View {
        let options = invite.kind.specials(in: store.game)
        let suggestedDay = invite.nextDay.flatMap { $0 > today ? $0 : nil }
        let day = onSuggestedDay ? (suggestedDay ?? today) : today
        let replay = album.contains { $0.id == invite.id }
        return VStack(alignment: .leading, spacing: 8) {
            Label(invite.title, systemImage: invite.theme.symbol).font(.system(size: 15, weight: .bold, design: .serif))
            Text(invite.theme.fill(invite.theme.invitation, guest: invite.guestName, cafe: store.game.cafeName))
                .font(.system(size: 11, design: .rounded))
            if let suggestedDay {
                Picker("Day", selection: $onSuggestedDay) {
                    Text("Today").tag(false)
                    Text("Day \(suggestedDay)").tag(true)
                }.pickerStyle(.segmented).accessibilityIdentifier("bookingDay")
            }
            Menu {
                Button("Usual menu") { special = nil }
                ForEach(options) { item in Button(item.name) { special = item.id } }
            } label: {
                Label(specialName(special).map { "Special: \(invite.theme.special($0))" } ?? "Special: usual menu", systemImage: "fork.knife")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }.accessibilityIdentifier("specialMenu")
            Text(invite.kind.theme.needsIngredient == nil ? "Guests order it at the usual price, from today's stock." : "Bakes only. Guests order at the usual price, from today's stock.")
                .font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss)
            Toggle(isOn: $decorations) { Text("Party garlands").font(.system(size: 12, design: .rounded)) }
                .tint(Color.moss).accessibilityIdentifier("partyDecor")
            Text("Garlands are just for the day. Your furniture stays exactly where you put it.")
                .font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss)
            Button(day == today ? (replay ? "Replay today" : "Host today") : (replay ? "Replay on day \(day)" : "Plan for day \(day)")) {
                let choice = special, garlands = decorations
                store.manage { $0.book(invite.id, day: day, recipeID: choice, decorations: garlands) }
            }.buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("hostToday")
        }.padding(10).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: "F6E8C8"), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// A small HUD plaque so a planned gathering is visible before and during service.
struct CelebrationBanner: View {
    let store: GameStore
    let open: () -> Void
    var body: some View {
        if let plan = store.location.booking, !plan.hosted {
            let today = plan.day <= store.game.day
            let arrived = today && store.game.phase == .service && store.game.tick >= plan.kind.theme.orderTick && store.location.operating
            Button(action: open) {
                Label(plan.title + (arrived ? " · guests are here" : today ? " · today" : " · day \(plan.day)"), systemImage: plan.kind.theme.symbol)
                    .font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Color.ink)
                    .padding(.horizontal, 10).padding(.vertical, 6)
            }.buttonStyle(.plain).floatingPaper(radius: 10)
                .accessibilityIdentifier("bookingStatus")
        }
    }
}

/// The evening keepsake, shown on the day report.
struct CelebrationReviewNote: View {
    let location: CafeLocation
    var body: some View {
        if let card = location.celebratedToday {
            VStack(spacing: 3) {
                Label(card.title, systemImage: card.kind.theme.symbol).font(.system(size: 14, weight: .bold, design: .serif))
                Text(card.story + (card.gift.map { " Keepsake: \($0)." } ?? ""))
                    .font(.system(size: 11, design: .rounded)).multilineTextAlignment(.center)
                    .accessibilityIdentifier("celebration-\(card.kind.rawValue)")
            }.padding(8).frame(maxWidth: .infinity).background(Color(hex: "F6E8C8"), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

extension PixelPainter {
    /// Temporary paper garlands across the back walls. Drawn over the room, never stored as furniture.
    func celebrationGarland(_ theme: CelebrationTheme, layout: CafeLayout, time: TimeInterval) {
        let sign = layout.sign.map { ($0.x - 4)...($0.x + 117) }
        for wall in layout.walls.values.sorted(by: { $0.tile.column < $1.tile.column }) {
            // Strung low enough to cross the window tops, where it reads below the HUD plaques.
            let x = CafeLayout.x(wall.tile.column), y = wall.top + 9
            let sway = time == 0 ? 0 : (sin(time * 1.6 + Double(wall.tile.column)) > 0.6 ? 1.0 : 0)
            for i in 0..<44 {
                let px = x + Double(i)
                if sign?.contains(px) == true { continue }
                rect(px, y + (2.5 * sin(Double.pi * Double(i) / 44)).rounded(), 1, 1, "6E5843")
            }
            for flag in 0..<4 {
                let fx = x + 3 + Double(flag) * 10
                if sign?.contains(fx) == true || sign?.contains(fx + 7) == true { continue }
                let fy = y + 1 + (2.5 * sin(Double.pi * (fx - x) / 44)).rounded() + (flag % 2 == 0 ? sway : 0)
                let color = theme.colors[(wall.tile.column * 5 + flag) % theme.colors.count]
                for (row, width) in [7.0, 7, 5, 5, 3, 3, 1].enumerated() { rect(fx + (7 - width) / 2, fy + Double(row), width, 1, color) }
                rect(fx + 1, fy + 1, 2, 1, "FFF6E4")
            }
        }
    }
}
