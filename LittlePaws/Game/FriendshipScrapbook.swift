import SwiftUI

struct ScrapbookLink: View {
    let store: GameStore
    let open: (Neighbour) -> Void

    var body: some View {
        let cafe = store.location
        let waiting = Neighbour.allCases.first { guest in
            store.neighborhood.locations.first { $0.id == guest.cafeID }?.page(for: guest).canAnswer == true
        }
        let featured = waiting ?? cafe.resident
        Button {
            open(featured)
        } label: {
            HStack {
                NeighbourPortrait(guest: featured).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Friendship scrapbook").font(.system(size: 16, weight: .bold, design: .serif))
                    Text(waiting.map { "A question from \($0.name)" } ?? "Today · " + cafe.todaysNeighbours.map(\.name).joined(separator: ", "))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                }
                Spacer()
                Image(systemName: "chevron.right")
            }.padding(7).background(Color(hex: "F3DCAC"), in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain).accessibilityIdentifier("friendshipScrapbook")
    }
}

struct FriendshipScrapbook: View {
    let store: GameStore
    @State var guest: Neighbour
    let close: () -> Void

    private func cafe(for neighbour: Neighbour) -> CafeLocation? {
        store.neighborhood.locations.first { $0.id == neighbour.cafeID }
    }
    private var location: CafeLocation? { cafe(for: guest) }
    private var page: FriendshipPage { location?.page(for: guest) ?? FriendshipPage() }
    private var day: Int { store.game.day }
    private var here: Bool { location?.seatedNeighbours.contains(guest) == true }
    private var visits: String {
        if here && page.visits == 0 { return "First visit" }
        if page.visits == 0 { return "Yet to meet" }
        return "\(page.visits) \(page.visits == 1 ? "visit" : "visits")"
    }
    private var cafeName: String {
        location?.state.cafeName ?? CafeSite.all.first { $0.id == guest.cafeID }?.name ?? ""
    }
    private var usual: String {
        location?.state.menu.first { $0.id == guest.usual }?.name ?? Recipe.all.first { $0.id == guest.usual }?.name ?? ""
    }
    private var habit: String {
        guard let index = Neighbour.rounds.firstIndex(of: guest) else { return "Every open day" }
        let interval = Neighbour.rounds.count
        let next = day + (index + interval - (day - 1) % interval) % interval
        return "Every \(interval) days · " + (next == day ? "today" : "next on day \(next)")
    }
    private var birthday: String {
        guest.birthdays.map { date in
            let next = guest.nextBirthday(date.day, from: day)
            let when = next == day ? "today!" : "day \(next)"
            return guest == .otters ? "\(date.name) \(when)" : "Birthday · \(when)"
        }.joined(separator: " · ")
    }

    var body: some View {
        ZStack {
            Color.ink.opacity(0.56).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "book.pages.fill")
                    Text("Friendship scrapbook").font(.system(size: 21, weight: .bold, design: .serif))
                    Spacer()
                    Text("Day \(day)").fontWeight(.bold)
                    Button(action: close) {
                        Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44)
                    }.accessibilityLabel("Close scrapbook")
                }.padding(.leading, 18).foregroundStyle(Color.paper).background(Color(hex: "71503C"))
                HStack(spacing: 0) {
                    ScrollView { profile.padding(14) }.frame(maxWidth: .infinity)
                    Rectangle().fill(Color(hex: "D7B785")).frame(width: 3)
                    ScrollView { memories.padding(14) }.frame(maxWidth: .infinity)
                        .background(Color(hex: "FFF5DF"))
                }.id(guest)
                HStack(spacing: 3) {
                    ForEach(Neighbour.allCases) { friend in
                        let waiting = cafe(for: friend)?.page(for: friend).canAnswer == true
                        Button { guest = friend } label: {
                            VStack(spacing: 2) {
                                NeighbourPortrait(guest: friend).frame(width: 33, height: 33)
                                Text(friend.name).font(.system(size: 11, weight: .bold, design: .rounded))
                                    .lineLimit(1).minimumScaleFactor(0.75)
                            }.padding(.vertical, 4).frame(maxWidth: .infinity)
                                .background(guest == friend ? Color.paper : Color.clear, in: RoundedRectangle(cornerRadius: 7))
                                .overlay(alignment: .topTrailing) {
                                    if waiting { Image(systemName: "envelope.fill").foregroundStyle(Color(hex: "98432F")).padding(4) }
                                }
                        }
                        .accessibilityIdentifier("friend-\(friend.id)")
                        .accessibilityValue(waiting ? "Question waiting" : "")
                        .accessibilityAddTraits(guest == friend ? .isSelected : [])
                    }
                }.padding(5).background(Color(hex: "E4C391"))
            }.buttonStyle(.plain).font(.system(size: 13, design: .rounded))
                .foregroundStyle(Color.ink).frame(maxWidth: 770, maxHeight: 430)
                .floatingPaper(radius: 14).padding(12)
        }.accessibilityAddTraits(.isModal)
    }

    private var profile: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                NeighbourPortrait(guest: guest)
                    .padding(5).frame(width: 70, height: 70)
                    .background(Color(hex: "E5E6BF")).border(.white, width: 4)
                    .rotationEffect(.degrees(-4))
                VStack(alignment: .leading, spacing: 3) {
                    Text(guest.name).font(.system(size: 24, weight: .bold, design: .serif))
                    Text(guest.story.portrait).fontWeight(.semibold)
                    Text("\(visits) · \(cafeName)").foregroundStyle(Color.moss)
                }
            }
            Divider()
            Label("Usual · \(usual)", systemImage: "cup.and.saucer.fill")
            Label("Favourite seat · \(page.seat(for: guest).rawValue)", systemImage: "chair.fill")
            Label(habit, systemImage: "calendar")
            Label(birthday, systemImage: "birthday.cake.fill")
            if let choice = page.choice, page.inProgress {
                Label(guest.story.path(choice).habit, systemImage: "heart.fill")
            }
            if page.cardSigned {
                Label("Card ready for the next birthday visit", systemImage: "envelope.fill").foregroundStyle(Color.moss)
            } else if page.visits > 0 {
                Button("Sign a birthday card") {
                    store.manage { $0.signCard(for: guest) }
                }.buttonStyle(CozyButtonStyle())
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var memories: some View {
        VStack(alignment: .leading, spacing: 9) {
            if page.canAnswer {
                Text("A question for you").font(.system(size: 18, weight: .bold, design: .serif))
                Text(guest.story.question).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    reply(.first)
                    reply(.second)
                }
                Text("Choose once, whenever you like.").font(.caption).foregroundStyle(Color.moss)
                Divider()
            }
            if here && page.visits == 1 {
                Text(guest.story.question)
                Text("Reply here after today’s visit.").font(.caption).foregroundStyle(Color.moss)
                Divider()
            }
            if !page.gifts.isEmpty {
                HStack {
                    Image(systemName: "gift.fill").foregroundStyle(Color.clay)
                    Text(page.gifts.map { Furniture.find($0).name }.joined(separator: " · ")).fontWeight(.bold)
                }
            }
            if let order = page.lastOrder { Text("\(here ? "At the table" : "Last order") · \(order)").foregroundStyle(Color.moss) }
            Text("Memories").font(.system(size: 18, weight: .bold, design: .serif))
            if let last = page.lastCardDay, let name = guest.birthday(on: last) {
                Label("Day \(last) · \(name) took home our birthday card, signed with two tiny pawprints.", systemImage: "envelope")
            }
            if let last = page.birthdayDay, last != page.lastCardDay, let name = guest.birthday(on: last) {
                Label("Day \(last) · We made a birthday wish with \(name).", systemImage: "birthday.cake")
            }
            if page.memories.isEmpty {
                if location == nil {
                    Text("Open \(cafeName) to meet \(guest.name).")
                } else if page.visits == 0 {
                    Text(here ? guest.story.meeting : "Our first memory goes here after a day together at \(cafeName).")
                } else {
                    Text("\(guest.name) was already a friend when we started this book.")
                }
            }
            ForEach(Array(page.memories.enumerated().reversed()), id: \.offset) { _, memory in
                if !page.canAnswer || memory.text != guest.story.question {
                    Text("Day \(memory.day)").font(.caption.bold()).foregroundStyle(Color.moss)
                    Text(memory.text).fixedSize(horizontal: false, vertical: true)
                    Divider()
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func reply(_ choice: StoryChoice) -> some View {
        Button(guest.story.path(choice).answer) {
            store.manage { $0.answer(guest, with: choice) }
        }.buttonStyle(CozyButtonStyle()).fixedSize(horizontal: false, vertical: true)
    }
}
