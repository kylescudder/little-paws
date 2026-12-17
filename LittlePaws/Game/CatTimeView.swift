import SwiftUI

/// Morning visits are independent of service, assignments and the player's room.
struct CatTimeView: View {
    let store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var selection: String?

    var body: some View {
        let team = store.game.staff
        let selected = team.first { $0.id == selection } ?? team.first
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button { dismiss() } label: {
                    Label("Back to team", systemImage: "chevron.left")
                        .frame(height: 44).contentShape(Rectangle())
                }
                Divider().frame(height: 24)
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(team) { friend in
                            let current = friend.id == selected?.id
                            Button { selection = friend.id } label: {
                                HStack(spacing: 3) {
                                    CatPortrait(cat: friend).frame(width: 33, height: 33)
                                    Text(friend.name)
                                }
                                .padding(.horizontal, 9).frame(height: 44)
                                .background(current ? Color(hex: "E7CB92") : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                            }
                            .accessibilityLabel(friend.name)
                            .accessibilityIdentifier("choose-\(friend.id)")
                            .accessibilityAddTraits(current ? .isSelected : [])
                        }
                    }
                }.scrollIndicators(.hidden).frame(height: 44)
            }.font(.system(size: 14, weight: .bold, design: .rounded))
            Divider()
            if let selected {
                CatVisit(store: store, cat: selected).id(selected.id)
            }
        }
        .buttonStyle(.plain)
        .font(.system(size: 13, design: .rounded))
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 18).padding(.vertical, 10)
        .frame(maxWidth: 960, maxHeight: 550)
        .floatingPaper(radius: 16)
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "536451").ignoresSafeArea())
        .accessibilityAction(.escape) { dismiss() }
    }
}

private struct CatVisit: View {
    let store: GameStore
    let cat: CatStaff
    @State private var moment: CatMemory?
    @State private var page = Page.visit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private enum Page { case visit, memories, invite }
    private var neighbours: [CatStaff] { store.neighborhood.locations.flatMap { $0.state.staff } }
    private var still: Bool {
        #if DEBUG
        if store.reduceMotionForTesting { return true }
        #endif
        return reduceMotion || scenePhase != .active || store.game.phase != .preparation
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(spacing: 6) {
                HStack {
                    Text(cat.name).font(.system(size: 22, weight: .bold, design: .serif))
                    Spacer()
                    if let day = store.neighborhood.nextStaffBirthday(for: cat.id) {
                        let birthday = day == store.game.day ? "Birthday today" : "Birthday · Day \(day)"
                        Label(birthday, systemImage: "birthday.cake.fill")
                            .accessibilityLabel(birthday)
                    }
                }
                Button { visit(.pet) } label: {
                    // A memory can be replayed from either side, even after a move.
                    let friend = neighbours.first { $0.id == moment?.friendID }
                    let invited = moment?.isGuest == true
                    CatTimeArt(cat: invited ? friend ?? cat : cat, guest: invited ? cat : friend,
                               activity: moment?.activity, still: still)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.ink.opacity(0.4), lineWidth: 2))
                }.accessibilityLabel("Pet \(cat.name)")
                Text(moment?.text ?? cat.personality)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 52).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("cat-reaction")
            }.frame(maxWidth: .infinity)
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(page == .visit ? "Time together" : page == .invite ? cat.profile.talent : "Memories")
                        .font(.system(size: 19, weight: .bold, design: .serif))
                    Spacer()
                    Button { page = page == .visit ? .memories : .visit } label: {
                        Label(page == .visit ? "Memories" : "Back", systemImage: page == .visit ? "book.fill" : "chevron.left")
                            .fontWeight(.bold).frame(minHeight: 36)
                    }
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 9) {
                        switch page {
                        case .visit: choices
                        case .invite: invitations
                        case .memories: memories
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }.id(page)
            }.frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder private var choices: some View {
        let profile = cat.profile
        Text("Loves \(profile.treat.label.lowercased()) and the \(profile.toy.label.lowercased()) · Passes on \(profile.pass.label.lowercased())")
            .foregroundStyle(Color.moss)
        row([.pet, .quiet])
        row([.salmon, .chicken])
        row([.ribbon, .ball, .bell])
        if cat.story != nil {
            Button { page = .invite } label: {
                Label(profile.talent, systemImage: "sparkles").frame(maxWidth: .infinity)
            }.buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("cat-talent")
        } else {
            Text(cat.favouriteMoments.isEmpty
                 ? "Share two different things \(cat.name) enjoys to discover a story and a talent."
                 : "Try one more thing \(cat.name) enjoys to discover a story and a talent.")
        }
        Text("Treats and toys are free. Visit as often as you like.").font(.footnote).foregroundStyle(Color.moss)
    }

    private func row(_ activities: [CatActivity]) -> some View {
        HStack(spacing: 6) {
            ForEach(activities, id: \.self) { activity in
                Button { visit(activity) } label: {
                    Text(activity.label).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
                }
                .buttonStyle(CozyButtonStyle(accent: activity == moment?.activity))
            }
        }
    }

    @ViewBuilder private var invitations: some View {
        Text("Who will join \(cat.name)?")
        Button("Just me") { visit(.talent) }.buttonStyle(CozyButtonStyle())
        ForEach(store.game.staff.filter { $0.id != cat.id }) { friend in
            Button { visit(.talent, inviting: friend.id) } label: {
                HStack {
                    CatPortrait(cat: friend).frame(width: 38, height: 38)
                    Text("Invite \(friend.name)")
                    Spacer()
                    if cat.friendIDs.contains(friend.id) { Image(systemName: "heart.fill") }
                }
            }.buttonStyle(CozyButtonStyle()).accessibilityIdentifier("invite-\(friend.id)")
        }
    }

    @ViewBuilder private var memories: some View {
        if let story = cat.story {
            Text(cat.profile.talent).font(.system(size: 16, weight: .bold, design: .serif))
            Text(story).fixedSize(horizontal: false, vertical: true)
        }
        let friends = neighbours.filter { cat.friendIDs.contains($0.id) }
        if !friends.isEmpty {
            Label("Friends · " + friends.map(\.name).joined(separator: ", "), systemImage: "heart.fill").bold()
        }
        let moments = cat.memories ?? []
        if moments.isEmpty { Text("Your first moments together will go here.") }
        ForEach(moments.indices.reversed(), id: \.self) { i in
            let memory = moments[i]
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Day \(memory.day) · \(memory.activity.label)").bold().foregroundStyle(Color.moss)
                    Text(memory.text).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button { moment = memory } label: {
                    Image(systemName: moment == memory ? "heart.fill" : "play.circle")
                        .font(.title3).frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Replay \(memory.text)")
                .accessibilityIdentifier("replay-\(memory.isGuest ? "guest" : "host")-\(memory.friendID ?? memory.activity.rawValue)")
            }
        }
    }

    private func visit(_ activity: CatActivity, inviting id: String? = nil) {
        store.perform { game in
            guard let visit = game.spendTime(with: cat.id, doing: activity, inviting: id) else { return nil }
            moment = visit
            page = .visit
            return nil
        }
    }
}
