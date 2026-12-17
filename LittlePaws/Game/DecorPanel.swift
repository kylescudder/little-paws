import SwiftUI

/// The decorating catalogue: furniture with styles and colours, then floors and walls.
struct DecorPanel: View {
    enum Section: String, CaseIterable, Identifiable {
        case furniture = "Items", floor = "Floor", walls = "Walls", room = "Room", ideas = "Ideas", outside = "Outside", layouts = "Layouts"
        var id: String { rawValue }
    }
    @Bindable var store: GameStore
    /// Opening a piece or switching sections starts from the top of the panel.
    var scrollToTop: () -> Void = {}
    @State private var section: Section = .furniture
    @State private var category: DecorCategory = .lamps
    @State private var collectionOnly = false
    @State private var favouritesOnly = false
    @State private var piece: String?
    @State private var expandPlot: RoomPlot?
    private var preparing: Bool { store.game.phase == .preparation }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionPicker
            if !preparing {
                Text("Browse freely. Buying, placing and changing finishes wait until before opening, while the café is quiet.")
                    .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
            }
            switch section {
            case .furniture:
                if let piece { detail(Furniture.find(piece)) } else { catalogue }
            case .floor: surfaces(.floor)
            case .walls: surfaces(.wall)
            case .room: room
            case .ideas:
                ActivityGuide(store: store) { item in
                    category = item.category
                    piece = item.id
                    section = .furniture
                }
            case .outside: OutsidePanel(store: store)
            case .layouts: LayoutsPanel(store: store)
            }
        }
        .onChange(of: piece) { _, _ in scrollToTop() }
        .onChange(of: section) { _, _ in scrollToTop() }
        .onDisappear { store.save() }
    }

    /// Seven sections in two rows, so every label stays readable in the narrow landscape panel.
    /// Undo and redo sit beside them for every kind of decorating.
    private var sectionPicker: some View {
        HStack(alignment: .center, spacing: 6) {
            WrapGrid(Section.allCases, columns: 4, spacing: 3) { option in
                Button { section = option } label: {
                    Text(option.rawValue).font(.system(size: 11, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, minHeight: 28)
                        .foregroundStyle(section == option ? Color.paper : Color.ink)
                        .background(section == option ? Color.moss : Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.rawValue)
                .accessibilityAddTraits(section == option ? .isSelected : [])
            }.accessibilityIdentifier("decorSection")
            if preparing { DesignHistoryButtons(store: store).fixedSize() }
        }
    }

    private var catalogue: some View {
        let items = Furniture.all.filter { $0.category == category && (!collectionOnly || store.game.owned[$0.id, default: 0] > 0) }
        let filter = Binding<String>(get: { favouritesOnly ? "favourites" : category.rawValue }, set: { value in
            favouritesOnly = value == "favourites"
            if let chosen = DecorCategory(rawValue: value) { category = chosen }
        })
        // Pieces come first so the short landscape panel opens straight onto them.
        return VStack(alignment: .leading, spacing: 10) {
            // One compact row of tools, so the cards below are fully visible on a landscape phone.
            HStack(spacing: 6) {
                Picker("Category", selection: filter) {
                    Label("Favourites", systemImage: "heart").tag("favourites")
                    ForEach(DecorCategory.allCases, id: \.self) { Text($0.rawValue).tag($0.rawValue) }
                }
                    .tint(Color.moss).fixedSize()
                Spacer(minLength: 0)
                Toggle(isOn: $collectionOnly) { Text("Owned").font(.system(size: 11, weight: .semibold, design: .rounded)).lineLimit(1).fixedSize() }
                    .toggleStyle(.button).tint(Color.moss)
                Group {
                    Button { if store.removing { store.stopDecorating() } else { store.startRemoving() } } label: { Image(systemName: "archivebox") }
                        .accessibilityLabel(store.removing ? "Stop storing" : "Store a piece")
                    Button { store.startRestyling() } label: { Image(systemName: "paintbrush") }
                        .accessibilityLabel("Restyle a piece").accessibilityIdentifier("restylePiece")
                }.buttonStyle(CozyButtonStyle()).disabled(!preparing)
            }
            if favouritesOnly {
                FavouritesGrid(store: store) { piece = $0 }
            } else {
                WrapGrid(items, columns: 2, spacing: 8) { card($0) }
                if items.isEmpty { Text("Nothing stored here yet.").font(.system(size: 11, design: .rounded)) }
            }
            Text("\(Furniture.all.count) pieces · \(Furniture.all.reduce(0) { $0 + $1.looks }) looks to discover. Bought pieces stay yours. The box stores a piece; the brush restyles one in your café for free.")
                .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
            Text("Reading nooks: \(store.game.readingNooks.count) of \(GameState.maxReaders). A comfy chair beside a lamp invites a reader to stay with a book and a warm drink.")
                .font(.system(size: 10, design: .rounded)).accessibilityIdentifier("readingNookHint")
        }
    }

    private func card(_ item: Furniture) -> some View {
        VStack(spacing: 3) {
            FurniturePortrait(item: item, look: store.look(for: item.id)).frame(height: 50)
            Text(item.name).font(.system(size: 12, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.75)
            Text("\(item.styles.count) styles · \(item.palettes.count) colours").font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss)
            tags(item)
            Text("\(item.price) coins · \(store.game.owned[item.id, default: 0]) stored").font(.system(size: 9, design: .rounded))
            Button("Customise") { piece = item.id }
                .buttonStyle(CozyButtonStyle()).accessibilityLabel("Customise \(item.name)")
        }
        .padding(6).frame(maxWidth: .infinity).background(Color(hex: "EEE3C8"))
        .contentShape(Rectangle()).onTapGesture { piece = item.id }
    }

    @ViewBuilder private func tags(_ item: Furniture) -> some View {
        if item.isComfy { Text("Comfy · reading nook by a lamp").font(.system(size: 9, weight: .semibold, design: .rounded)).foregroundStyle(Color.moss) }
        if item.category == .lamps { Text("Lights the tiles around it").font(.system(size: 9, weight: .semibold, design: .rounded)).foregroundStyle(Color.moss) }
    }

    private func detail(_ item: Furniture) -> some View {
        let look = store.look(for: item.id)
        let owned = store.game.owned[item.id, default: 0]
        return VStack(alignment: .leading, spacing: 9) {
            Button { piece = nil } label: {
                Label("All \(item.category.rawValue.lowercased())", systemImage: "chevron.left").font(.system(size: 12, weight: .semibold, design: .rounded))
            }.buttonStyle(.plain).foregroundStyle(Color.moss)
            FurniturePortrait(item: item, look: look)
                .frame(maxWidth: .infinity).frame(height: 104)
                .background(Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 8))
                .accessibilityElement().accessibilityLabel("\(item.name) preview")
                .accessibilityValue("\(item.style(look.style).name), \(item.palette(look.palette).name)")
            HStack {
                Text(item.name).font(.system(size: 18, weight: .bold, design: .serif))
                Spacer()
                FavouriteButton(store: store, id: item.id, look: look)
            }
            Text("\(item.style(look.style).name) · \(item.palette(look.palette).name)")
                .font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundStyle(Color.moss)
                .accessibilityIdentifier("chosenLook")
            tags(item)
            if let hint = item.activityHint {
                Text(hint).font(.system(size: 11, design: .rounded))
            }
            if ["garden-table", "window-counter"].contains(item.id),
               CafeLayout(store.game).suggestedTiles(for: item.id, game: store.game).isEmpty {
                Text("No free spots right now. A new piece will stay in storage until you make space.")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
            }
            if item.id == "noticeboard", let request = store.game.boardRequest {
                Text("Today’s request · \(request.name)").font(.system(size: 11, weight: .bold, design: .rounded))
            }
            LookPicker(item: item, look: look, layout: .grid) { store.choose($0, for: item.id) }
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(item.price) coins").font(.system(size: 13, weight: .bold, design: .rounded))
                    Text("\(owned) stored").font(.system(size: 10, design: .rounded))
                }
                Spacer()
                if owned > 0 {
                    Button("Place") { store.startPlacing(item.id) }
                        .buttonStyle(CozyButtonStyle(accent: true)).accessibilityLabel("Place \(item.name)")
                }
                Button("Buy") { store.buy(item.id) }
                    .buttonStyle(CozyButtonStyle(accent: owned == 0)).accessibilityLabel("Buy \(item.name)")
            }.disabled(!preparing)
            Text("You can change the style and colour of any piece in your café later with Restyle a piece.")
                .font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss)
        }
    }

    /// Building work from a top-down plan: pick any 2×2 square touching the café, see where it
    /// goes, then pay. Each square costs more than the last.
    private var room: some View {
        let game = store.game
        return VStack(alignment: .leading, spacing: 10) {
            Text("Room to grow").font(.system(size: 18, weight: .bold, design: .serif))
            Text("\(game.expansionCount) new \(game.expansionCount == 1 ? "square" : "squares") · \(game.seats) seats")
                .font(.system(size: 11, weight: .semibold, design: .rounded)).accessibilityIdentifier("roomSize")
            Text("Tap any square touching the café to see where it could grow.")
                .font(.system(size: 10, design: .rounded))
            RoomPlan(game: game, selected: expandPlot) { expandPlot = $0 }
            if let cost = game.nextExpansionCost {
                if let plot = expandPlot, game.buyablePlots.contains(plot) {
                    PaperBox {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("A new square \(CafeRoom.describe(plot))").font(.system(size: 14, weight: .bold, design: .serif))
                                .accessibilityIdentifier("expandPreview")
                            Text(plot.y < 0
                                 ? "Adds 2 × 2 tiles. The back wall moves back with it, and any wall pieces there move too."
                                 : "Adds 2 × 2 tiles of floor. Your furniture stays where it is.")
                                .font(.system(size: 11, design: .rounded))
                            HStack {
                                Text("\(cost) coins").font(.system(size: 13, weight: .bold, design: .rounded))
                                Spacer()
                                Button("Expand") {
                                    store.perform { $0.expand(plot) }
                                    if store.game.plots.contains(plot) { expandPlot = nil }
                                }
                                .buttonStyle(CozyButtonStyle(accent: true))
                                .accessibilityLabel("Buy this square")
                                .accessibilityIdentifier("expandRoom")
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    Text("Next square: \(cost) coins").font(.system(size: 12, weight: .bold, design: .rounded))
                }
            } else {
                Text("This café is as big as the street allows. Fill every corner.").font(.system(size: 11, design: .rounded))
            }
            Text("Every new square costs \(CafeRoom.baseCost.formatted()) coins more than the last: " + (1...4).map { CafeRoom.cost(number: $0).formatted() }.joined(separator: ", ") + "… The kitchen keeps its back wall and the path to the door stays clear.")
                .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
        }.disabled(!preparing)
    }

    private func surfaces(_ kind: SurfaceSwatch.Kind) -> some View {
        let patterns = kind == .floor ? FloorStyle.all : WallStyle.all
        let current = kind == .floor ? store.game.floor : store.game.wall
        let noun = kind == .floor ? "floor" : "walls"
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                SurfaceSwatch(kind: kind, finish: current).frame(width: 60, height: 42)
                    .overlay(Rectangle().strokeBorder(Color.ink.opacity(0.25), lineWidth: 1))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your \(noun)").font(.system(size: 11, weight: .bold, design: .rounded))
                    Text(current.name.prefix(1).uppercased() + current.name.dropFirst()).font(.system(size: 14, weight: .bold, design: .serif))
                }
            }
            Text("All finishes are included. Try as many as you like.").font(.system(size: 10, design: .rounded))
            ForEach(patterns) { pattern in
                VStack(alignment: .leading, spacing: 5) {
                    Text(pattern.name).font(.system(size: 14, weight: .bold, design: .serif))
                    WrapGrid(pattern.palettes, columns: 4, spacing: 6) { palette in
                            let finish = SurfaceFinish(pattern: pattern, palette: palette)
                            let selected = finish.id == current.id
                            Button {
                                if kind == .floor { store.game.setFloor(finish.id) } else { store.game.setWall(finish.id) }
                                store.save()
                            } label: {
                                VStack(spacing: 2) {
                                    SurfaceSwatch(kind: kind, finish: finish).frame(height: 36)
                                        .overlay(Rectangle().strokeBorder(selected ? Color.moss : Color.ink.opacity(0.2), lineWidth: selected ? 3 : 1))
                                        .overlay(alignment: .topTrailing) {
                                            if selected { Image(systemName: "checkmark.circle.fill").font(.system(size: 12)).foregroundStyle(Color.paper, Color.moss).padding(2) }
                                        }
                                    Text(palette.name).font(.system(size: 8, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Use \(finish.name) \(noun)")
                            .accessibilityValue(selected ? "Selected" : "Not selected")
                    }
                }
            }
        }.disabled(!preparing)
    }
}

/// Styles drawn as real thumbnails, then colourway swatches. Used in the catalogue and the
/// placement dock, so a piece can be changed before it is placed and after.
struct LookPicker: View {
    enum Layout { case grid, strip }
    var item: Furniture
    var look: FurnitureLook
    var layout: Layout
    var onChange: (FurnitureLook) -> Void

    var body: some View {
        if layout == .grid {
            VStack(alignment: .leading, spacing: 6) {
                label(item.styleLabel, item.style(look.style).name)
                WrapGrid(item.styles, columns: 5, spacing: 5) { styleButton($0) }
                label(item.paletteLabel, item.palette(look.palette).name)
                WrapGrid(item.palettes, columns: 8, spacing: 2) { paletteButton($0) }
            }
        } else {
            // One compact scrolling row, so the dock never hides the front of the café.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    styleButtons
                    Rectangle().fill(Color.ink.opacity(0.2)).frame(width: 1, height: 28).padding(.horizontal, 3)
                    paletteButtons
                }
            }
        }
    }
    private var styleButtons: some View { ForEach(item.styles) { styleButton($0) } }
    private var paletteButtons: some View { ForEach(item.palettes) { paletteButton($0) } }
    private func styleButton(_ style: DecorStyle) -> some View {
        let candidate = FurnitureLook(style: style.id, palette: look.palette)
        let selected = style.id == look.style
        return Button { onChange(candidate) } label: {
            VStack(spacing: 1) {
                FurniturePortrait(item: item, look: candidate)
                    .frame(width: layout == .grid ? 52 : 34, height: layout == .grid ? 48 : 34)
                    .background(Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(selected ? Color.moss : Color.ink.opacity(0.12), lineWidth: selected ? 2.5 : 1))
                if layout == .grid {
                    Text(style.name).font(.system(size: 8, weight: selected ? .bold : .regular, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7).frame(width: 54)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(style.name) \(item.styleLabel.lowercased())")
        .accessibilityValue(selected ? "Selected" : "Not selected")
    }
    private func paletteButton(_ palette: DecorPalette) -> some View {
        let selected = palette.id == look.palette
        return Button { onChange(.init(style: look.style, palette: palette.id)) } label: {
            PaletteSwatch(palette: palette, selected: selected, size: layout == .grid ? 26 : 22)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(palette.name) \(item.paletteLabel.lowercased())")
        .accessibilityValue(selected ? "Selected" : "Not selected")
    }
    private func label(_ title: String, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(title).font(.system(size: 11, weight: .bold, design: .rounded))
            Text(value).font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
        }
    }
}

struct PaletteSwatch: View {
    var palette: DecorPalette
    var selected: Bool
    var size: CGFloat = 26
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(palette.colors.prefix(3).enumerated()), id: \.offset) { Color(hex: $0.element) }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.ink.opacity(0.3), lineWidth: 1))
        .padding(3)
        .overlay(Circle().strokeBorder(selected ? Color.moss : Color.clear, lineWidth: 2.5))
    }
}

/// A plain, non-lazy grid with a fixed column count. Every cell exists even when scrolled out of
/// view, so VoiceOver and UI tests can reach all of the catalogue.
struct WrapGrid<Item: Identifiable, Cell: View>: View {
    var items: [Item]
    var columns: Int
    var spacing: CGFloat
    var cell: (Item) -> Cell
    init<Items: Collection>(_ items: Items, columns: Int, spacing: CGFloat, @ViewBuilder cell: @escaping (Item) -> Cell) where Items.Element == Item {
        self.items = Array(items)
        self.columns = columns
        self.spacing = spacing
        self.cell = cell
    }
    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            ForEach(Array(stride(from: 0, to: items.count, by: columns)), id: \.self) { start in
                let row = items[start..<min(start + columns, items.count)]
                HStack(alignment: .top, spacing: spacing) {
                    ForEach(row) { cell($0).frame(maxWidth: .infinity) }
                    ForEach(0..<(columns - row.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                }
            }
        }
    }
}
