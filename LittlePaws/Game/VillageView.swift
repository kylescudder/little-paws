import SwiftUI

/// Opens the village from Places: a summary of projects, post and stamps.
struct VillageLink: View {
    let store: GameStore
    let open: () -> Void
    var body: some View {
        let world = store.neighborhood
        let unread = world.unreadMail
        let waiting = VillagePlace.allCases.first(where: world.visitorWaiting)
        Button(action: open) {
            HStack(spacing: 10) {
                Image(systemName: "map.fill").font(.system(size: 22)).foregroundStyle(Color.moss).frame(width: 36)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Neighbourhood map").font(.system(size: 16, weight: .bold, design: .serif))
                    let fresh = world.stampsToday.count
                    Text(waiting.map { "\($0.story.visitor) is waiting at \($0.name)" }
                         ?? "\(world.restoredPlaces.count) of \(VillagePlace.allCases.count) places restored · \(world.stampCount) stamps")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                    if fresh > 0 {
                        Text("\(fresh) new \(fresh == 1 ? "stamp" : "stamps") in the achievement book").font(.system(size: 10, weight: .bold, design: .rounded)).foregroundStyle(Color.clay)
                    }
                    if unread > 0 {
                        Text("\(unread) new \(unread == 1 ? "letter" : "letters") in the post").font(.system(size: 10, weight: .bold, design: .rounded)).foregroundStyle(Color.clay)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
            }.padding(8).background(Color(hex: "F3DCAC"), in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain).accessibilityIdentifier("openVillage")
    }
}

struct VillageView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case map = "Map", post = "Post", book = "Stamps", gazette = "Gazette"
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .map: "map"
            case .post: "envelope"
            case .book: "seal"
            case .gazette: "newspaper"
            }
        }
    }
    @Bindable var store: GameStore
    let close: () -> Void
    @State private var tab: Tab = .map
    @State private var selected: VillagePlace?
    @State private var letter: String?

    private var world: Neighborhood { store.neighborhood }

    var body: some View {
        ZStack {
            Color.ink.opacity(0.56).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "map.fill")
                    Text("Paw Lane").font(.system(size: 20, weight: .bold, design: .serif)).padding(.trailing, 8)
                    ForEach(Tab.allCases) { item in
                        Button { tab = item } label: {
                            HStack(spacing: 4) {
                                Image(systemName: item.symbol)
                                Text(item.rawValue)
                                if item == .post && world.unreadMail > 0 {
                                    Text("\(world.unreadMail)").font(.system(size: 10, weight: .heavy, design: .rounded))
                                        .padding(.horizontal, 5).background(Color.clay, in: Capsule())
                                }
                            }
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .padding(.horizontal, 10).frame(height: 32)
                            .background(tab == item ? Color.paper.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        }.buttonStyle(.plain).accessibilityIdentifier("village-\(item.rawValue)")
                            .accessibilityAddTraits(tab == item ? .isSelected : [])
                    }
                    Spacer()
                    Text("Day \(world.villageDay)").fontWeight(.bold)
                    Button(action: close) {
                        Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44)
                    }.accessibilityLabel("Close map")
                }.padding(.leading, 16).foregroundStyle(Color.paper).background(Color(hex: "71503C"))
                Group {
                    switch tab {
                    case .map: mapPage
                    case .post: postPage
                    case .book: bookPage
                    case .gazette: gazettePage
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.paper)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: "BA8B56"), lineWidth: 2))
            .padding(.horizontal, 28).padding(.vertical, 14)
            .foregroundStyle(Color.ink)
        }
    }

    // MARK: Map

    private var mapPage: some View {
        HStack(spacing: 0) {
            GeometryReader { geometry in
                let size = geometry.size
                let scale = min(size.width / VillageMapLayout.size.width, size.height / VillageMapLayout.size.height)
                let dx = (size.width - VillageMapLayout.size.width * scale) / 2
                let dy = (size.height - VillageMapLayout.size.height * scale) / 2
                ZStack(alignment: .topLeading) {
                    VillageMapArt(world: world, season: store.season, selected: selected)
                    ForEach(VillagePlace.allCases) { place in
                        let frame = VillageMapLayout.frame(place)
                        Button { selected = place } label: { Color.clear.contentShape(Rectangle()) }
                            .buttonStyle(.plain)
                            .frame(width: frame.width * scale, height: frame.height * scale)
                            .offset(x: dx + frame.minX * scale, y: dy + frame.minY * scale)
                            .accessibilityLabel(place.name)
                            .accessibilityValue(status(place))
                            .accessibilityIdentifier("landmark-\(place.id)")
                    }
                }
            }
            .padding(10)
            .background(Color(hex: "E9D7B3"))
            ScrollView {
                Group {
                    if let selected { placeCard(selected) } else { overview }
                }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
            }.frame(width: 300)
        }
    }

    private func status(_ place: VillagePlace) -> String {
        if world.visitorWaiting(place) { return "Restored · \(place.story.visitor) is waiting" }
        if world.restoredDay(place) != nil { return "Restored" }
        return world.goodwill >= place.goodwill ? "Needs help · \(place.cost) coins" : "Needs help · \(place.goodwill) goodwill"
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Our neighbourhood").font(.system(size: 20, weight: .bold, design: .serif))
            Text("Surplus from the cafés can mend the places everyone shares. Tap a place on the map.")
                .font(.system(size: 12, design: .rounded))
            ForEach(VillagePlace.allCases) { place in
                Button { selected = place } label: {
                    HStack {
                        Image(systemName: place.symbol).frame(width: 22)
                        Text(place.name).font(.system(size: 13, weight: .bold, design: .rounded))
                        Spacer()
                        Text(status(place)).font(.system(size: 10, design: .rounded)).multilineTextAlignment(.trailing)
                    }.padding(.vertical, 6)
                }.buttonStyle(.plain)
                Divider()
            }
            Text("Purse: \(world.coins) coins · Goodwill: \(world.goodwill)").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Color.moss)
        }
    }

    @ViewBuilder private func placeCard(_ place: VillagePlace) -> some View {
        let story = place.story
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button { selected = nil } label: { Image(systemName: "chevron.left").frame(width: 32, height: 32) }
                    .buttonStyle(.plain).accessibilityLabel("All places")
                Image(systemName: place.symbol)
                Text(place.name).font(.system(size: 19, weight: .bold, design: .serif))
            }
            VillageVignette(world: world, place: place, season: store.season)
                .frame(height: 120).frame(maxWidth: .infinity)
                .background(Color(hex: "E9D7B3")).clipShape(RoundedRectangle(cornerRadius: 8))
            if let day = world.restoredDay(place) {
                restoredCard(place, day: day)
            } else if world.goodwill < place.goodwill {
                Text("The neighbours are talking").font(.system(size: 14, weight: .bold, design: .serif))
                Text(story.request).font(.system(size: 12, design: .rounded))
                ProgressView(value: Double(world.goodwill), total: Double(place.goodwill)).tint(Color.moss)
                Text("They’ll ask for help at \(place.goodwill) neighbourhood goodwill (\(world.goodwill) so far).")
                    .font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
            } else {
                Text("A community project").font(.system(size: 14, weight: .bold, design: .serif))
                Text(story.request).font(.system(size: 12, design: .rounded))
                Text("\(place.cost) coins from the shared purse. \(world.villageReserve) always stay behind for pay and supplies.")
                    .font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
                let problem = world.restorationProblem(place)
                Button("Restore for \(place.cost) coins") { store.manage { $0.restore(place) } }
                    .buttonStyle(CozyButtonStyle(accent: true))
                    .disabled(problem != nil)
                    .accessibilityIdentifier("restore-\(place.id)")
                if let problem { Text(problem).font(.system(size: 11, design: .rounded)).foregroundStyle(Color.clay) }
            }
        }
    }

    @ViewBuilder private func restoredCard(_ place: VillagePlace, day: Int) -> some View {
        let story = place.story
        Text("Restored on day \(day)" + (world.sponsorName(for: place).map { " · thanks to \($0)" } ?? ""))
            .font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Color.moss)
        if world.outings(place) == 0 {
            Text(story.restoredNote).font(.system(size: 12, design: .rounded))
        } else {
            Text(world.moment(at: place)).font(.system(size: 12, design: .serif)).italic()
                .accessibilityIdentifier("moment-\(place.id)")
        }
        if world.visitedToday(place) {
            Label("Visited today · \(world.outings(place)) \(world.outings(place) == 1 ? "visit" : "visits") so far", systemImage: "checkmark")
                .font(.system(size: 11, design: .rounded))
        } else {
            Button(world.outings(place) == 0 ? story.action : "Visit \(place.name)") { store.manage { $0.visitLandmark(place) } }
                .buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("visit-\(place.id)")
        }
        if world.visitorWaiting(place) {
            PaperBox {
                VStack(alignment: .leading, spacing: 6) {
                    Text("A rare visitor").font(.system(size: 13, weight: .bold, design: .serif))
                    Text(story.visitorHint).font(.system(size: 11, design: .rounded))
                    Button("Say hello to \(story.visitor)") { store.manage { $0.meetVisitor(place) } }
                        .buttonStyle(CozyButtonStyle()).accessibilityIdentifier("meet-\(place.id)")
                }
            }
        } else if world.visitorMet(place) {
            Label("\(story.visitor)’s letter is in the post", systemImage: "envelope.open")
                .font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
        } else if let due = world.visitorDay(place) {
            Text("Word has spread. Someone may visit around day \(due).").font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
        }
    }

    // MARK: Post

    private var postPage: some View {
        let letters = world.mail
        let open = letters.first { $0.id == letter } ?? letters.first
        return HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    if letters.isEmpty {
                        Text("The post box is empty. Visit a restored place to send yourself a postcard.")
                            .font(.system(size: 12, design: .rounded)).padding(12)
                    }
                    ForEach(letters) { mail in
                        Button { letter = mail.id; store.neighborhood.openMail(mail.id); store.save() } label: {
                            HStack(spacing: 8) {
                                Image(systemName: mail.kind == .postcard ? "photo" : mail.kind == .thanks ? "heart.text.square" : "envelope")
                                    .foregroundStyle(Color(hex: mail.colour)).frame(width: 22)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mail.title).font(.system(size: 13, weight: .bold, design: .rounded))
                                    Text("Day \(mail.day)").font(.system(size: 10, design: .rounded))
                                }
                                Spacer()
                                if world.village?.opened.contains(mail.id) != true {
                                    Circle().fill(Color.clay).frame(width: 8, height: 8).accessibilityLabel("Unopened")
                                }
                            }.padding(8)
                                .background(open?.id == mail.id ? Color(hex: "F3DCAC") : .clear, in: RoundedRectangle(cornerRadius: 8))
                        }.buttonStyle(.plain).accessibilityIdentifier("mail-\(mail.id)")
                    }
                }.padding(10)
            }.frame(width: 230).background(Color(hex: "F1E2C4"))
            Group {
                if let open { letterView(open) } else { Spacer() }
            }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(18)
        }
        .onAppear {
            if let first = open?.id { store.neighborhood.openMail(first); store.save() }
        }
    }

    private func letterView(_ mail: VillageMail) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(mail.from).font(.system(size: 18, weight: .bold, design: .serif))
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 3).fill(Color(hex: mail.colour)).frame(width: 40, height: 46)
                    RoundedRectangle(cornerRadius: 2).strokeBorder(Color.paper, style: StrokeStyle(lineWidth: 2, dash: [3, 2])).frame(width: 34, height: 40)
                    Image(systemName: "pawprint.fill").foregroundStyle(Color.paper)
                }.accessibilityHidden(true)
            }
            Text("Day \(mail.day)").font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
            ScrollView {
                Text(mail.body).font(.system(size: 14, design: .serif)).lineSpacing(5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("letterBody")
            }
        }
        .padding(18)
        .background(Color(hex: mail.kind == .postcard ? "FBF3E2" : "FFF8EA"))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color(hex: mail.colour).opacity(0.6), lineWidth: mail.kind == .postcard ? 6 : 1.5))
        .shadow(color: Color.ink.opacity(0.15), radius: 4, y: 3)
    }

    // MARK: Achievement book

    private var bookPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Achievement book").font(.system(size: 20, weight: .bold, design: .serif))
                    Spacer()
                    Text("\(world.stampCount) of \(Achievement.all.count) stamps").font(.system(size: 12, weight: .bold, design: .rounded))
                        .accessibilityIdentifier("stampCount")
                }
                Text("Stamps mark progress you’ve already made. There’s no rush and nothing to lose. The three neighbourhood milestones still bring their coins at closing.")
                    .font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
                milestoneRow
                ForEach(Achievement.Chapter.allCases, id: \.self) { chapter in
                    Label(chapter.rawValue, systemImage: chapter.symbol).font(.system(size: 15, weight: .bold, design: .serif))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 10)], spacing: 10) {
                        ForEach(Achievement.all.filter { $0.chapter == chapter }) { stamp(for: $0) }
                    }
                }
            }.padding(16)
        }
    }

    private var milestoneRow: some View {
        let goals = [("first-week", "A week of welcomes", 150), ("three-cafes", "Three cafés", 250), ("trusted-team", "A trusted manager in each", 300)]
        return HStack(spacing: 10) {
            ForEach(goals, id: \.0) { goal in
                let done = world.milestones.contains(goal.0)
                Label("\(goal.1) · \(goal.2)", systemImage: done ? "checkmark.seal.fill" : "seal")
                    .font(.system(size: 11, weight: done ? .bold : .regular, design: .rounded))
                    .foregroundStyle(done ? Color.moss : Color.ink.opacity(0.7))
            }
        }
    }

    private func stamp(for achievement: Achievement) -> some View {
        let earned = world.stampDay(achievement)
        let progress = achievement.progress(world)
        return HStack(alignment: .top, spacing: 8) {
            ZStack {
                Circle().fill(earned == nil ? Color(hex: "E9D7B3") : Color(hex: "B5654A"))
                Circle().strokeBorder(Color.paper.opacity(earned == nil ? 0 : 0.8), style: StrokeStyle(lineWidth: 1.5, dash: [2, 2])).padding(3)
                Image(systemName: earned == nil ? "lock" : achievement.chapter.symbol)
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(earned == nil ? Color.ink.opacity(0.4) : Color.paper)
            }.frame(width: 40, height: 40).rotationEffect(.degrees(earned == nil ? 0 : -8)).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(achievement.title).font(.system(size: 12, weight: .bold, design: .rounded))
                Text(achievement.detail).font(.system(size: 10, design: .rounded))
                if let earned {
                    Text("Day \(earned)" + (achievement.gift.map { " · gift: \(Furniture.find($0).name.lowercased())" } ?? ""))
                        .font(.system(size: 10, weight: .semibold, design: .rounded)).foregroundStyle(Color.moss)
                } else {
                    Text("\(progress.done) of \(progress.goal)" + (achievement.gift.map { " · gift: \(Furniture.find($0).name.lowercased())" } ?? ""))
                        .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.ink.opacity(0.65))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(8).background(Color(hex: earned == nil ? "F6EAD2" : "F3DCAC"), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stamp-\(achievement.id)")
        .accessibilityValue(earned == nil ? "Not yet" : "Earned")
    }

    // MARK: Gazette

    private var gazettePage: some View {
        let paper = world.gazette(season: store.season)
        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("No. \(paper.edition)").font(.system(size: 10, weight: .bold, design: .monospaced))
                    Spacer()
                    Text("The Paw Lane Gazette").font(.system(size: 26, weight: .black, design: .serif))
                    Spacer()
                    Text("One biscuit").font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                Rectangle().fill(Color.ink).frame(height: 2)
                Text(paper.headline).font(.system(size: 22, weight: .bold, design: .serif)).accessibilityIdentifier("gazetteHeadline")
                Text(paper.standfirst).font(.system(size: 13, design: .serif)).italic()
                Rectangle().fill(Color.ink.opacity(0.4)).frame(height: 1)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), alignment: .top)], alignment: .leading, spacing: 14) {
                    ForEach(paper.columns) { column in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(column.title.uppercased()).font(.system(size: 11, weight: .heavy, design: .serif))
                            Text(column.body).font(.system(size: 12, design: .serif)).lineSpacing(3)
                        }.accessibilityElement(children: .combine).accessibilityIdentifier("gazette-\(column.id)")
                    }
                }
            }.padding(.horizontal, 26).padding(.vertical, 16)
        }.background(Color(hex: "F4EBD8"))
    }
}

/// Evening report line for stamps earned today, with any gifts they brought.
struct VillageReviewNote: View {
    let world: Neighborhood
    var body: some View {
        let stamps = world.stampsToday
        if !stamps.isEmpty {
            let gifts = stamps.compactMap(\.gift).map { Furniture.find($0).name.lowercased() }
            Label((stamps.count == 1 ? "New stamp: " : "New stamps: ") + stamps.map(\.title).joined(separator: " · ")
                  + (gifts.isEmpty ? "" : " · gifts in owned décor: " + gifts.joined(separator: ", ")), systemImage: "seal.fill")
                .font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundStyle(Color.clay)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("villageStamps")
        }
    }
}
