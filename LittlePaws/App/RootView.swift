import SwiftUI
import Combine

enum GamePanel: String, CaseIterable, Identifiable {
    case menu = "Menu", team = "Cats", pantry = "Pantry", decorate = "Decorate", journal = "Journal", calendar = "Calendar", places = "Places", manager = "Manager", settings = "Your café"
    var id: String { rawValue }
    var icon: String {
        switch self { case .menu: "cup.and.saucer"; case .team: "pawprint"; case .pantry: "shippingbox"; case .decorate: "lamp.table"; case .journal: "book.closed"; case .calendar: "calendar"; case .manager: "checklist"; case .places: "map"; case .settings: "house" }
    }
}
struct RootView: View {
    let store: GameStore
    @State private var showingMenu = true
    @State private var showSaveWarning = false
    @State private var sound = SoundDirector()

    var body: some View {
        ZStack {
            if showingMenu {
                MainMenu(store: store) {
                    store.enterCafe()
                    showingMenu = false
                }
            } else {
                CafeView(store: store) {
                    store.paused = true
                    store.stopDecorating()
                    if store.sandbox { store.leaveSandbox() } else { store.save() }
                    showingMenu = true
                }
            }
        }
        .environment(sound)
        .soundscape(store: store, sound: sound, inCafe: !showingMenu)
        .onAppear { showSaveWarning = store.saveWarning != nil }
        .alert("Saved café needs attention", isPresented: $showSaveWarning) {
            Button("Keep original save safe") { }
        } message: { Text(store.saveWarning ?? "") }
    }
}

private struct CafeView: View {
    @Bindable var store: GameStore
    let returnToMenu: () -> Void
    @State private var panel: GamePanel?
    @State private var scrapbook: Neighbour?
    @State private var villageOpen = false
    @State private var camera = CafeCamera()
    @State private var photoMode = false
    @State private var photoControls = true
    @State private var photoOutside = false
    @State private var pausedBeforePhoto = true
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private var isDecorating: Bool { store.isDecorating }
    private var tutorialTip: TutorialTip? {
        guard let guide = store.neighborhood.firstDayGuide, !isDecorating, store.message == nil else { return nil }
        switch store.game.phase {
        case .preparation:
            return guide.preparationTip(game: store.game, panel: panel)
        case .service:
            guard panel == nil, store.game.event == nil else { return nil }
            return guide.serviceTip(paused: store.paused)
        case .review:
            return nil
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let panelWidth = min(320, geometry.size.width * 0.46)
            let panelHeight = max(140, geometry.size.height - 122)
            ZStack(alignment: .topLeading) {
                CafeScene(store: store, camera: $camera) { interaction in
                    if photoMode { photoControls.toggle(); return }
                    switch interaction {
                    case .background: panel = nil
                    case .menu: panel = .menu
                    case .team: panel = .team
                    case .pantry: panel = .pantry
                    case .neighbour(let guest): scrapbook = guest
                    }
                }
                .ignoresSafeArea()

                if photoMode {
                    PhotoModeControls(store: store, camera: camera, screen: CGSize(
                        width: geometry.size.width + geometry.safeAreaInsets.leading + geometry.safeAreaInsets.trailing,
                        height: geometry.size.height + geometry.safeAreaInsets.top + geometry.safeAreaInsets.bottom),
                        outside: $photoOutside, showControls: $photoControls, exit: leavePhotoMode)
                } else {
                    VStack(spacing: 8) {
                        if store.game.phase != .review {
                            header
                            CelebrationBanner(store: store) { panel = .calendar }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Spacer(minLength: 0)
                        if let tutorialTip {
                            FirstDayCard(tip: tutorialTip, skip: store.skipTutorial)
                                .frame(width: min(340, geometry.size.width - panelWidth - 36))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if panel == nil && !isDecorating, let event = store.game.event {
                            Button {
                                if let id = event.neighbourID { scrapbook = Neighbour(rawValue: id) }
                                store.game.resolveEvent()
                                store.save()
                            } label: {
                                Label(event.action, systemImage: "heart.fill")
                            }.buttonStyle(CozyButtonStyle()).floatingPaper(radius: 10)
                        }
                        if isDecorating { placementDock }
                        else { footer }
                    }.padding(.horizontal, 12).padding(.vertical, 8)

                    if let panel {
                        managementPanel(panel)
                            .frame(width: panelWidth, height: panelHeight)
                            .floatingPaper(radius: 12)
                            .position(x: geometry.size.width - panelWidth / 2 - 12, y: 62 + panelHeight / 2)
                    }

                    if camera != CafeCamera() {
                        Button { camera = CafeCamera() } label: {
                            Image(systemName: "viewfinder").frame(width: 42, height: 42)
                        }.buttonStyle(.plain).floatingPaper(radius: 12)
                            .accessibilityLabel("Reset café view")
                            .position(x: 34, y: 84)
                    }

                }
                if let message = store.message {
                    HStack(spacing: 12) {
                        Text(message).font(.system(size: 12, weight: .semibold, design: .rounded))
                        Button("OK") { store.message = nil }.buttonStyle(CozyButtonStyle())
                    }.padding(10).floatingPaper(radius: 12)
                        .frame(maxWidth: min(560, geometry.size.width - 36))
                        .position(x: geometry.size.width / 2, y: 92)
                }
            }
            .foregroundStyle(Color.ink)
            .font(.system(size: 13, design: .rounded))
            .overlay { if store.game.phase == .review && !photoMode { reportOverlay } }
            .accessibilityHidden(scrapbook != nil || villageOpen)
            .overlay {
                if let scrapbook {
                    FriendshipScrapbook(store: store, guest: scrapbook) { self.scrapbook = nil }
                }
            }
            .overlay {
                if villageOpen { VillageView(store: store) { villageOpen = false } }
            }
        }
        .onReceive(timer) { _ in
            guard scenePhase == .active else { return }
            store.refreshCalendar()
            // Service waits while a scrapbook or the map covers the café.
            if scrapbook == nil && !villageOpen { store.tick() }
        }
        .onChange(of: scenePhase) { _, phase in if phase != .active { store.paused = true; store.save() } else { store.refreshCalendar() } }
        .onChange(of: store.selectedFurniture) { _, selected in if selected != nil { panel = nil } }
        .onChange(of: store.removing) { _, removing in if removing { panel = nil } }
        .onChange(of: store.restyling) { _, restyling in if restyling { panel = nil } }
        .onChange(of: store.neighborhood.activeID) { _, _ in camera = CafeCamera() }
        .onChange(of: panel) { _, panel in
            if let panel { store.visitedPanel(panel) }
        }
    }

    /// Photo mode freezes service while the player frames a shot, then restores what was running.
    private func enterPhotoMode() {
        panel = nil
        store.stopDecorating()
        pausedBeforePhoto = store.paused
        if store.game.phase == .service { store.paused = true }
        photoControls = true
        photoOutside = false
        photoMode = true
    }
    private func leavePhotoMode() {
        photoMode = false
        if store.game.phase == .service { store.paused = pausedBeforePhoto }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 8) {
            HStack(spacing: 4) {
                Button(action: returnToMenu) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 20, weight: .bold)).foregroundStyle(Color.moss)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("Main menu")
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(store.game.cafeName).font(.system(size: 19, weight: .bold, design: .serif)).lineLimit(1)
                        Button(action: enterPhotoMode) {
                            Image(systemName: "camera").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.moss)
                                .frame(width: 30, height: 28).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel("Photo mode").accessibilityIdentifier("photoMode")
                    }
                    HStack(spacing: 8) {
                        Text("\(store.game.seats) comfy seats")
                        Text("\(store.game.staff.count) helping paws")
                    }.font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss)
                }
            }.padding(.trailing, 12).padding(.vertical, 2).floatingPaper(radius: 12)
            Spacer(minLength: 6)
            Label(store.sandbox ? "∞ Sandbox" : "\(store.game.coins)", systemImage: "circle.fill")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Color(hex: "99733E"))
                .padding(.horizontal, 11).frame(height: 44).floatingPaper(radius: 12)
                .accessibilityIdentifier("coins")
            VStack(alignment: .leading, spacing: 3) {
                Text("Day \(store.game.day) · \(store.game.phase == .preparation ? (store.game.lowStock ? "Check Pantry" : "A fresh start") : store.game.clock)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                Label("\(store.season.rawValue) · \(store.weather.kind.label) · Level \(store.game.level)", systemImage:store.weather.kind.symbol)
                    .accessibilityIdentifier("weatherStatus")
                    .accessibilityValue("\(store.weather.daysRemaining) café \(store.weather.daysRemaining == 1 ? "day" : "days") in this weather spell")
                    .font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss)
            }.padding(.horizontal, 11).frame(height: 44).floatingPaper(radius: 12)
            if store.game.phase == .service {
                Button(action: store.toggleServicePause) {
                    Image(systemName: store.paused ? "play.fill" : "pause.fill").frame(width: 18)
                }.buttonStyle(CozyButtonStyle()).clipShape(RoundedRectangle(cornerRadius: 10))
                    .shadow(color: Color.ink.opacity(0.2), radius: 3, y: 2)
                    .accessibilityLabel(store.paused ? "Resume service" : "Pause service")
                    .tutorialHighlight(tutorialTip?.target == .pause || tutorialTip?.target == .resume)
                Button("\(store.speed)×", action: store.cycleServiceSpeed)
                    .buttonStyle(CozyButtonStyle()).clipShape(RoundedRectangle(cornerRadius: 10))
                    .shadow(color: Color.ink.opacity(0.2), radius: 3, y: 2)
                    .accessibilityLabel("Service speed \(store.speed) times")
                    .tutorialHighlight(tutorialTip?.target == .speed)
            } else {
                Button {
                    panel = nil
                    store.stopDecorating()
                    store.open()
                } label: { Label("Open café", systemImage: "sun.max") }
                    .buttonStyle(CozyButtonStyle(accent: true)).clipShape(RoundedRectangle(cornerRadius: 10))
                    .shadow(color: Color.ink.opacity(0.2), radius: 3, y: 2)
                    .accessibilityIdentifier("openCafe")
                    .tutorialHighlight(tutorialTip?.target == .open)
            }
        }.frame(height: 46)
    }

    private var footer: some View {
        HStack(spacing: 3) {
            ForEach(GamePanel.allCases) { item in
                Button {
                    panel = panel == item ? nil : item
                    store.stopDecorating()
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon).font(.system(size: 18))
                        Text(item.rawValue).font(.system(size: 9, weight: .semibold, design: .rounded))
                    }.frame(width: 56, height: 46)
                        .foregroundStyle(panel == item ? Color.paper : Color.ink)
                        .background(panel == item ? Color.moss : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain).accessibilityIdentifier("tab\(item.rawValue)")
                    .tutorialHighlight(tutorialTip?.target == .panel(item))
            }
        }.padding(5).floatingPaper(radius: 16)
            .frame(maxWidth: .infinity)
    }

    /// The piece whose look the dock can change: the one being placed, or the one being restyled.
    private var dockTarget: (item: Furniture, look: FurnitureLook)? {
        if let selected = store.selectedFurniture { return (Furniture.find(selected), store.look(for: selected)) }
        if let piece = store.restyleTargetPiece { return (piece.item, piece.look) }
        return nil
    }
    private var dockTitle: String {
        if store.removing { return "Tap a piece to store it" }
        if store.restyling { return store.restyleTargetPiece.map { "Restyling \($0.item.name)" } ?? "Tap a piece to restyle it" }
        return "Placing \(Furniture.find(store.selectedFurniture ?? "").name)"
    }
    private var placementDock: some View {
        HStack(spacing: 10) {
            if let target = dockTarget {
                FurniturePortrait(item: target.item, look: target.look).frame(width: 36, height: 38)
            } else {
                Image(systemName: store.restyling ? "paintbrush" : "archivebox").font(.system(size: 20)).foregroundStyle(Color.moss)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(dockTitle).font(.system(size: 12, weight: .bold, design: .rounded)).lineLimit(1)
                Text(dockTarget.map { "\($0.item.style($0.look.style).name) · \($0.item.palette($0.look.palette).name)" } ?? "Tap a tile · drag to look around · pinch to zoom")
                    .font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss).lineLimit(1)
                    .accessibilityIdentifier("dockLook")
            }.frame(minWidth: 120, alignment: .leading).fixedSize(horizontal: dockTarget == nil, vertical: false)
            if let target = dockTarget {
                LookPicker(item: target.item, look: target.look, layout: .strip) { look in
                    if store.restyling { store.restyle(look) } else { store.choose(look, for: target.item.id) }
                }
            } else { Spacer(minLength: 4) }
            DesignHistoryButtons(store: store).fixedSize()
            Button("Catalogue") {
                store.stopDecorating()
                panel = .decorate
            }.buttonStyle(CozyButtonStyle())
            Button("Done") { store.stopDecorating() }
                .buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("finishDecorating")
        }.padding(7).floatingPaper(radius: 14).frame(maxWidth: dockTarget == nil ? 560 : 860)
    }
    @ViewBuilder private func managementPanel(_ panel: GamePanel) -> some View {
        VStack(spacing:0) {
            HStack {
                Text(panel == .team ? "The little team" : panel.rawValue).font(.system(size:19,weight:.bold,design:.serif))
                Spacer()
                Button { self.panel = nil; store.stopDecorating() } label: { Image(systemName:"xmark").frame(width:32,height:36) }.buttonStyle(.plain).accessibilityLabel("Close panel")
            }.padding(.horizontal,12)
            Rectangle().fill(Color(hex:"D3BD94")).frame(height:1)
            ScrollViewReader { proxy in
                ScrollView {
                    Color.clear.frame(height: 0).id("panelTop")
                    Group {
                        switch panel {
                        case .menu: MenuPanel(store:store)
                        case .team: StaffPanel(store:store)
                        case .pantry: PantryPanel(store:store)
                        case .decorate: DecorPanel(store:store) { proxy.scrollTo("panelTop", anchor: .top) }
                        case .journal: JournalPanel(store:store) { scrapbook = $0 }
                        case .calendar: CalendarPanel(store:store)
                        case .manager: ManagerPanel(store:store)
                        case .places: PlacesPanel(store:store) { villageOpen = true }
                        case .settings: CafeSettingsPanel(store:store)
                        }
                    }.padding(12)
                }
            }
        }
    }
    private var reportOverlay: some View {
        ZStack {
            Color.ink.opacity(0.45).ignoresSafeArea()
            EveningBook(game: store.game) {
                VStack(spacing: 6) {
                    HStack {
                        Image(systemName:"moon.stars").foregroundStyle(Color.moss)
                        Text("A lovely little day").font(.system(size:24,weight:.bold,design:.serif))
                    }
                    Text("Day \(store.game.day) · \(store.game.report.served) happy visits").font(.system(size:12,design:.rounded))
                    HStack(spacing:28) {
                        reportMetric("Earned",store.game.report.revenue)
                        reportMetric("Fair pay",store.game.report.wages)
                        reportMetric("Upkeep",store.game.report.upkeep)
                        reportMetric("Supplies",store.game.report.supplies)
                    }
                    if store.game.report.investments > 0 { Text("Investments: \(store.game.report.investments) coins").font(.system(size:11,design:.rounded)) }
                    if store.game.report.publicity > 0 { Text("Local notice · \(store.game.report.publicity) coins") }
                    if let reward = store.game.report.reward { Text("Neighbourhood gifts · +\(reward) coins") }
                    if let note = RecipeReportNote(report: store.game.report).text { Text(note).font(.system(size:11,design:.rounded)).foregroundStyle(Color.moss) }
                    Text("Day balance: \(store.game.report.profit >= 0 ? "+" : "")\(store.game.report.profit) coins")
                        .font(.system(size:13,weight:.bold,design:.rounded))
                    if !store.game.readingNooks.isEmpty {
                        let readers = store.game.readingNooks.count
                        Text(readers == 1 ? "A reader stayed all afternoon in your lamplit nook." : "\(readers) readers stayed all afternoon in your lamplit nooks.").font(.system(size:11,design:.rounded))
                    }
                    CelebrationReviewNote(location: store.location)
                    VillageReviewNote(world: store.neighborhood)
                    if let outside = store.game.report.patioGuests, outside > 0 {
                        Text(outside == 1 ? "A guest enjoyed their cup at a patio table." : "\(outside) guests enjoyed their cups at your patio tables.").font(.system(size:11,design:.rounded))
                            .accessibilityIdentifier("patioReviewNote")
                    }
                    if let inside = store.game.report.shelteredGuests, inside > 0 {
                        Text("The patio stayed quiet. \(inside) \(inside == 1 ? "guest" : "guests") who might have sat outside found a cosy seat indoors.").font(.system(size:11,design:.rounded)).multilineTextAlignment(.center)
                            .accessibilityIdentifier("patioReviewNote")
                    }
                    if store.game.report.missed > 0 { Text("\(store.game.report.missed) missed orders · See Reviews for tips.").font(.system(size:11,design:.rounded)).multilineTextAlignment(.center) }
                    if store.creative.album.contains(where: { $0.kind == .day && $0.day == store.game.day }) {
                        Label("A picture of today is in your album.", systemImage: "photo").font(.system(size:11,design:.rounded))
                            .accessibilityIdentifier("dayMemoryNote")
                    }
                    if store.game.report.grant > 0 { Text("The neighbourhood fund sent \(store.game.report.grant) coins to help you along.").font(.system(size:11,design:.rounded)) }
                    if store.neighborhood.locations.count > 1 {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Around the neighbourhood").font(.system(size: 16, weight: .bold, design: .serif))
                            ForEach(store.neighborhood.locations) { cafe in
                                HStack {
                                    Text(cafe.state.cafeName)
                                    Spacer()
                                    Text("\(cafe.state.report.served) visits · \(cafe.state.report.profit) coins")
                                }.font(.system(size: 11, design: .rounded))
                            }
                            Text("Shared purse: \(store.neighborhood.coins) coins").font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                    }
                    if store.neighborhood.firstDayGuide != nil {
                        Text("Your balance is sales minus costs. Tomorrow, try Pantry → Forecast to restock before opening.")
                            .font(.system(size: 12, design: .rounded)).foregroundStyle(Color.moss)
                            .multilineTextAlignment(.center).accessibilityIdentifier("firstDayReview")
                    } else {
                        Text("Everyone has been paid. Time to put our paws up.").font(.system(size:12,design:.rounded)).foregroundStyle(Color.moss)
                    }
                }
            } actions: {
                HStack {
                    Button("Main menu", action: returnToMenu).buttonStyle(CozyButtonStyle())
                    Button("A brand-new day") { store.nextDay() }.buttonStyle(CozyButtonStyle(accent:true)).accessibilityIdentifier("nextDay")
                }
            }
        }
    }
    private func reportMetric(_ title:String,_ value:Int) -> some View {
        VStack(spacing:4) { Text("\(value)").font(.system(size:20,weight:.bold,design:.rounded)); Text(title).font(.system(size:10,design:.rounded)) }
    }
}
