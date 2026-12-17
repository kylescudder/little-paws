import SwiftUI

/// Undo and redo for decorating. Purchases stay owned; undoing one returns the piece to storage.
struct DesignHistoryButtons: View {
    let store: GameStore
    var body: some View {
        HStack(spacing: 6) {
            Button { store.undoDesign() } label: { Image(systemName: "arrow.uturn.backward") }
                .disabled(!store.canUndo).accessibilityLabel("Undo decorating")
            Button { store.redoDesign() } label: { Image(systemName: "arrow.uturn.forward") }
                .disabled(!store.canRedo).accessibilityLabel("Redo decorating")
        }.buttonStyle(CozyButtonStyle())
    }
}

/// A heart that keeps the piece in its current look among the player's favourites.
struct FavouriteButton: View {
    let store: GameStore
    let id: String
    let look: FurnitureLook
    var body: some View {
        let on = store.isFavourite(id, look: look)
        Button { store.toggleFavourite(id, look: look) } label: {
            Image(systemName: on ? "heart.fill" : "heart").foregroundStyle(on ? Color.clay : Color.ink)
        }
        .buttonStyle(CozyButtonStyle())
        .accessibilityLabel(on ? "Remove from favourites" : "Add to favourites")
        .accessibilityIdentifier("favouriteLook")
    }
}

/// Favourite looks from every category, ready to buy or place again.
struct FavouritesGrid: View {
    let store: GameStore
    let open: (String) -> Void
    var body: some View {
        let favourites = store.creative.favourites
        if favourites.isEmpty {
            Text("Tap the heart on any piece to keep its look here.").font(.system(size: 11, design: .rounded))
        }
        WrapGrid(favourites, columns: 2, spacing: 8) { favourite in
            let item = Furniture.find(favourite.furnitureID)
            Button {
                store.choose(favourite.look, for: item.id)
                open(item.id)
            } label: {
                VStack(spacing: 3) {
                    FurniturePortrait(item: item, look: favourite.look).frame(height: 50)
                    Text(item.name).font(.system(size: 12, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.75)
                    Text("\(item.style(favourite.look.style).name) · \(item.palette(favourite.look.palette).name)")
                        .font(.system(size: 9, design: .rounded)).foregroundStyle(Color.moss).lineLimit(1)
                    Text("\(store.game.owned[item.id, default: 0]) stored").font(.system(size: 9, design: .rounded))
                }.padding(6).frame(maxWidth: .infinity).background(Color(hex: "EEE3C8"))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Favourite \(item.name), \(item.style(favourite.look.style).name), \(item.palette(favourite.look.palette).name)")
        }
    }
}

/// Façade, awning, sign, beds and patio. Finishes are free; patio pieces come from storage.
struct OutsidePanel: View {
    @Bindable var store: GameStore
    @State private var spot: Int?
    private var preparing: Bool { store.game.phase == .preparation }

    var body: some View {
        let outside = store.game.exteriorOrDefault
        VStack(alignment: .leading, spacing: 11) {
            StreetView(game: store.game, season: store.season, weather: store.weather, guestsWelcome: store.location.operating)
                .frame(height: 138).clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.ink.opacity(0.25), lineWidth: 1))
            Text("Paint, awnings, signs, beds and paving are free. Patio pieces come from your stored furniture.")
                .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
            heading("Façade", outside.facade.name)
            paints(selected: outside.facade, noun: "façade") { paint in store.finishExterior { $0.facade = paint } }
            heading("Awning", outside.awning == .none ? "None" : "\(outside.awning.name) · \(outside.awningColor.name)")
            chips(CafeExterior.Awning.allCases, selected: outside.awning, title: \.name, label: { "\($0.name) awning" }) { style in store.finishExterior { $0.awning = style } }
            if outside.awning != .none {
                paints(selected: outside.awningColor, noun: "awning") { paint in store.finishExterior { $0.awningColor = paint } }
            }
            heading("Sign", outside.sign.name)
            chips(CafeExterior.SignStyle.allCases, selected: outside.sign, title: \.name, label: { $0.name }) { style in store.finishExterior { $0.sign = style } }
            HStack(spacing: 5) {
                ForEach(CafeExterior.signColors, id: \.self) { color in
                    Button { store.perform { $0.signColor = color; return nil } } label: {
                        RoundedRectangle(cornerRadius: 4).fill(Color(hex: color)).frame(width: 26, height: 26)
                            .overlay { if store.game.signColor == color { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.paper) } }
                    }.buttonStyle(.plain).accessibilityLabel("Sign colour \(color)")
                        .accessibilityValue(store.game.signColor == color ? "Selected" : "Not selected")
                }
            }
            heading("Garden beds", "\(outside.leftBed.name) · \(outside.rightBed.name)")
            Text("Left of the door").font(.system(size: 10, design: .rounded))
            chips(CafeExterior.Bed.allCases, selected: outside.leftBed, title: \.name, label: { "Left bed \($0.name)" }) { bed in store.finishExterior { $0.leftBed = bed } }
            Text("Right of the door").font(.system(size: 10, design: .rounded))
            chips(CafeExterior.Bed.allCases, selected: outside.rightBed, title: \.name, label: { "Right bed \($0.name)" }) { bed in store.finishExterior { $0.rightBed = bed } }
            heading("Patio", "\(outside.patio.count) \(outside.patio.count == 1 ? "piece" : "pieces") · \(outside.patioSeats) seats outside")
                .accessibilityIdentifier("patioSummary")
            Text("Each patio table welcomes a pair of guests during service, up to three tables. On rain or snow days they sit inside instead, so no visit is lost.")
                .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
                .accessibilityIdentifier("patioDiningHint")
            chips(CafeExterior.Paving.allCases, selected: outside.paving, title: \.name, label: { "\($0.name) paving" }) { paving in store.finishExterior { $0.paving = paving } }
            patio(outside)
        }
        .disabled(!preparing)
    }

    private func heading(_ title: String, _ value: String) -> some View {
        HStack(spacing: 5) {
            Text(title).font(.system(size: 14, weight: .bold, design: .serif))
            Text(value).font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss).lineLimit(1)
        }.accessibilityElement(children: .combine)
    }

    private func paints(selected: CafeExterior.Paint, noun: String, choose: @escaping (CafeExterior.Paint) -> Void) -> some View {
        HStack(spacing: 5) {
            ForEach(CafeExterior.Paint.allCases) { paint in
                Button { choose(paint) } label: {
                    Circle().fill(Color(hex: paint.tones.main)).frame(width: 26, height: 26)
                        .overlay(Circle().strokeBorder(Color.ink.opacity(0.3), lineWidth: 1))
                        .padding(2)
                        .overlay(Circle().strokeBorder(paint == selected ? Color.moss : .clear, lineWidth: 2.5))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(paint.name) \(noun)")
                .accessibilityValue(paint == selected ? "Selected" : "Not selected")
            }
        }
    }

    private func chips<Option: Identifiable & Equatable>(_ options: [Option], selected: Option, title: @escaping (Option) -> String, label: @escaping (Option) -> String, choose: @escaping (Option) -> Void) -> some View {
        WrapGrid(options, columns: 3, spacing: 5) { option in
            Button { choose(option) } label: {
                Text(title(option))
                    .font(.system(size: 10, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 30)
                    .foregroundStyle(option == selected ? Color.paper : Color.ink)
                    .background(option == selected ? Color.moss : Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label(option))
            .accessibilityValue(option == selected ? "Selected" : "Not selected")
        }
    }

    @ViewBuilder private func patio(_ outside: CafeExterior) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<CafeExterior.patioSpots, id: \.self) { index in
                if index == 3 { Rectangle().fill(Color.ink.opacity(0.2)).frame(width: 1, height: 36).padding(.horizontal, 3) }
                let piece = outside.piece(at: index)
                Button { spot = spot == index ? nil : index } label: {
                    Group {
                        if let piece { FurniturePortrait(item: piece.item, look: piece.look) }
                        else { Image(systemName: "plus").foregroundStyle(Color.moss) }
                    }
                    .frame(maxWidth: .infinity).frame(height: 40)
                    .background(Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(spot == index ? Color.moss : Color.ink.opacity(0.15), lineWidth: spot == index ? 2.5 : 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Patio spot \(index + 1)")
                .accessibilityValue(piece?.item.name ?? "Empty")
            }
        }
        if let spot {
            if let piece = outside.piece(at: spot) {
                HStack {
                    Text("\(piece.item.name) · \(piece.item.style(piece.look.style).name)").font(.system(size: 11, weight: .semibold, design: .rounded))
                    Spacer()
                    Button("Store") { store.storeOutside(spot: spot) }.buttonStyle(CozyButtonStyle())
                        .accessibilityLabel("Store the \(piece.item.name.lowercased()) from the patio")
                }
            } else {
                let candidates = Furniture.all.filter { CafeExterior.patioCategories.contains($0.category) && store.game.owned[$0.id, default: 0] > 0 }
                if candidates.isEmpty {
                    Text("Buy tables, chairs, plants or lamps in Furniture, then set them out here.").font(.system(size: 10, design: .rounded))
                }
                WrapGrid(candidates, columns: 3, spacing: 5) { item in
                    Button { store.placeOutside(item.id, spot: spot) } label: {
                        VStack(spacing: 2) {
                            FurniturePortrait(item: item, look: store.look(for: item.id)).frame(height: 34)
                            Text(item.name).font(.system(size: 9, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
                            Text("\(store.game.owned[item.id, default: 0]) stored").font(.system(size: 8, design: .rounded))
                        }.padding(4).frame(maxWidth: .infinity).background(Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Put \(item.name) outside")
                }
            }
        }
    }
}

/// Saved layouts and presets. Applying one stores today's pieces, reuses what the café owns and
/// buys only what is missing, after showing the price.
struct LayoutsPanel: View {
    @Bindable var store: GameStore
    @State private var name = ""
    @State private var replacing: String?
    @State private var pending: Pending?
    @State private var deleting: SavedLayout?
    private var preparing: Bool { store.game.phase == .preparation }

    struct Pending: Identifiable {
        var id: String { title }
        var title: String
        var design: CafeDesign
        var cost: Int
        var missing: Int
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Save this arrangement").font(.system(size: 15, weight: .bold, design: .serif))
            HStack(spacing: 6) {
                TextField("Layout name", text: $name).textFieldStyle(.roundedBorder).font(.system(size: 12, design: .rounded))
                    .accessibilityIdentifier("layoutName")
                Button("Save") {
                    if store.layoutNamed(name) != nil { replacing = name }
                    else if store.saveLayout(name) { name = "" }
                }.buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("saveLayout")
            }
            Text("Layouts remember furniture, looks, floor, walls, sign and the outside. Use one in any café that it fits.")
                .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
            if !store.creative.layouts.isEmpty {
                Text("Your layouts").font(.system(size: 15, weight: .bold, design: .serif))
                ForEach(store.creative.layouts) { layout in
                    row(layout.name, detail: nil, design: layout.design, layout: layout)
                }
            }
            Text("Presets").font(.system(size: 15, weight: .bold, design: .serif))
            ForEach(LayoutPreset.all) { preset in
                row(preset.name, detail: preset.blurb, design: preset.design, layout: nil)
            }
        }
        .disabled(!preparing)
        .alert("Use \(pending?.title ?? "this layout")?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), presenting: pending) { layout in
            Button("Cancel", role: .cancel) {}
            Button(layout.cost > 0 ? "Buy and arrange" : "Arrange") { store.applyLayout(layout.design, approvedCost: layout.cost) }
        } message: { layout in
            Text(layout.cost > 0
                 ? "Today's pieces go into storage. \(layout.missing) missing \(layout.missing == 1 ? "piece costs" : "pieces cost") \(layout.cost) coins. You can undo the arrangement; bought pieces stay yours."
                 : "Today's pieces go into storage and nothing needs buying. You can undo this.")
        }
        .alert("Replace “\(replacing ?? "")”?", isPresented: Binding(get: { replacing != nil }, set: { if !$0 { replacing = nil } })) {
            Button("Cancel", role: .cancel) {}
            Button("Replace", role: .destructive) { if store.saveLayout(replacing ?? "", replacing: true) { name = "" } }
        } message: { Text("A layout with this name already exists. Replace it with the café as it is now?") }
        .alert("Delete “\(deleting?.name ?? "")”?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { layout in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { store.deleteLayout(layout.id) }
        } message: { _ in Text("Your café stays as it is. Only the saved layout is removed.") }
    }

    private func row(_ title: String, detail: String?, design: CafeDesign, layout: SavedLayout?) -> some View {
        let result = Result { try store.game.layoutCost(design) }
        let missing = store.game.missingPieces(design).values.reduce(0, +)
        let status: String = switch result {
        case .success(0): "Uses pieces you own"
        case .success(let cost): "Buys \(missing) \(missing == 1 ? "piece" : "pieces") · \(cost) coins"
        case .failure(let error): error.localizedDescription
        }
        return HStack(spacing: 8) {
            VStack(spacing: 0) {
                SurfaceSwatch(kind: .wall, finish: WallStyle.resolve(design.walls)).frame(width: 40, height: 16)
                SurfaceSwatch(kind: .floor, finish: FloorStyle.resolve(design.floor)).frame(width: 40, height: 22)
            }.overlay(Rectangle().strokeBorder(Color.ink.opacity(0.25), lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .bold, design: .serif)).lineLimit(1)
                if let detail { Text(detail).font(.system(size: 9, design: .rounded)).lineLimit(2) }
                Text(status).font(.system(size: 9, weight: .semibold, design: .rounded)).foregroundStyle(Color.moss).lineLimit(2)
            }
            Spacer(minLength: 2)
            if let layout {
                Button { deleting = layout } label: { Image(systemName: "trash") }
                    .buttonStyle(CozyButtonStyle()).accessibilityLabel("Delete \(layout.name)")
            }
            Button("Use") {
                if case .success(let cost) = result { pending = Pending(title: title, design: design, cost: cost, missing: missing) }
            }
            .buttonStyle(CozyButtonStyle(accent: true)).disabled((try? result.get()) == nil)
            .accessibilityLabel("Use \(title)")
        }
        .padding(6).background(Color(hex: "EEE3C8"), in: RoundedRectangle(cornerRadius: 8))
    }
}
