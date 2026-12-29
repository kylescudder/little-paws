import SwiftUI

/// Today's menu and the illustrated recipe book share the Menu panel.
struct MenuPanel: View {
    enum Page: String, CaseIterable { case menu = "Today's menu", book = "Recipe book" }
    enum Filter: Hashable { case all, onMenu, chapter(RecipeChapter) }

    @Bindable var store: GameStore
    let close: () -> Void
    @State private var page = Page.menu
    @State private var filter = Filter.all
    @State private var keptOnScreen: Set<String> = []
    @State private var selected: String?

    private var game: GameState { store.game }
    private var preparing: Bool { game.phase == .preparation }

    var body: some View {
        PanelFrame(close: close) {
            HStack(spacing: 6) {
                ForEach(Page.allCases, id: \.self) { option in
                    Button { page = option } label: {
                        Text(option.rawValue).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CozyButtonStyle(accent: page == option))
                    .accessibilityAddTraits(page == option ? .isSelected : [])
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Menu page")
            .accessibilityIdentifier("menuPage")
        } content: { proxy in
            VStack(alignment: .leading, spacing: 8) {
                switch page {
                case .menu: menuPage
                case .book: bookPage
                }
            }
            .onChange(of: page) {
                filter = .all
                selected = nil
                keptOnScreen = []
                proxy.scrollTo("panelTop", anchor: .top)
            }
            .onChange(of: selected) { _, id in
                if id != nil { proxy.scrollTo("recipePage", anchor: .center) }
            }
        }
        .onDisappear { store.save() }
    }

    // MARK: Today's menu

    @ViewBuilder private var menuPage: some View {
        let enabled = game.menu.filter(\.enabled).count
        Text("\(enabled) on the menu · \(game.discoveredRecipes.count) of \(Recipe.all.count) recipes discovered. Prices and names can change before opening.")
            .font(.system(size: 11, design: .rounded))
        if let id = game.todaysSpecial, let recipe = Recipe.find(id) { specialCard(recipe) }
        if let id = game.signatureDish, let item = game.menu.first(where: { $0.id == id }) {
            Label("Signature dish: \(item.name)", systemImage: "star.fill")
                .font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Color.clay)
        }
        filterChips(menuFilters)
        let shown = game.menu.indices.filter { index in
            let item = game.menu[index]
            guard let recipe = Recipe.find(item.id) else { return false }
            switch filter {
            case .all: return true
            case .onMenu: return item.enabled || keptOnScreen.contains(item.id)
            case .chapter(let chapter): return recipe.chapter == chapter
            }
        }
        if shown.isEmpty {
            Text("Nothing here yet. New recipe pages arrive in the mornings.").font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
        }
        ForEach(shown, id: \.self) { index in
            if let recipe = Recipe.find(game.menu[index].id) {
                menuRow(index, recipe)
                Divider()
            }
        }
        if let next = Recipe.all.first(where: { !game.isDiscovered($0.id) }) {
            Label("Next page: \(next.name) · \(game.discoveryHint(next))", systemImage: "book.closed")
                .font(.system(size: 11, design: .rounded)).foregroundStyle(Color.ink.opacity(0.6))
        }
        Text("New recipes arrive in the recipe book in the morning. Higher prices may mean fewer orders.").font(.system(size: 10, design: .rounded))
    }

    private var menuFilters: [(Filter, String)] {
        let chapters = RecipeChapter.allCases.filter { chapter in game.discoveredRecipes.contains { $0.chapter == chapter } }
        return [(.all, "All"), (.onMenu, "On the menu")] + chapters.map { (.chapter($0), $0.rawValue) }
    }

    private func specialCard(_ recipe: Recipe) -> some View {
        let index = game.menu.firstIndex { $0.id == recipe.id }
        let name = index.map { game.menu[$0].name } ?? recipe.name
        let on = index.map { game.menu[$0].enabled } ?? false
        return HStack(spacing: 10) {
            DishPortrait(recipe: recipe).frame(width: 48, height: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text("Today's special").font(.system(size: 10, weight: .bold, design: .rounded)).foregroundStyle(Color.clay)
                Text(name).font(.system(size: 15, weight: .bold, design: .serif))
                Text(on ? "Guests ask for it more often today. Practice counts double." : "Add it to the menu and practice counts double today.")
                    .font(.system(size: 10, design: .rounded)).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if let index, !on {
                Button("Add") { setEnabled(index, true) }.buttonStyle(CozyButtonStyle(accent: true))
                    .disabled(!preparing).accessibilityLabel("Add \(name) to the menu")
            }
        }
        .padding(8).background(Color(hex: "F4E0B6")).overlay(Rectangle().strokeBorder(Color(hex: "CCA36E"), lineWidth: 1.5))
        .accessibilityElement(children: .contain).accessibilityIdentifier("todaysSpecial")
    }

    private func menuRow(_ index: Int, _ recipe: Recipe) -> some View {
        let item = game.menu[index]
        let mastery = game.mastery(of: recipe.id)
        return VStack(alignment: .leading, spacing: 7) {
            Toggle(isOn: Binding(get: { game.menu[index].enabled }, set: { setEnabled(index, $0) })) {
                HStack(spacing: 8) {
                    DishPortrait(recipe: recipe).frame(width: 40, height: 36)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name).font(.system(size: 14, weight: .bold, design: .serif))
                        HStack(spacing: 6) {
                            MasteryStars(mastery: mastery)
                            Text(mastery.label).font(.system(size: 10, design: .rounded))
                            if game.todaysSpecial == recipe.id { Badge(text: "Special") }
                            if game.signatureDish == recipe.id { Badge(text: "Signature") }
                        }
                    }
                }.frame(minHeight: CozyButtonStyle.minimumSize)
            }
            .accessibilityLabel(item.name)
            .tint(Color.moss).disabled(!preparing)
            Text("Co-op margin \(item.price - recipe.localCost) each · Prices above \(recipe.fairLimit) coins may reduce sales.")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
            Text(ingredientDescription(recipe)).font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
            TextField("Recipe name", text: $store.game.menu[index].name).textFieldStyle(.roundedBorder)
                .font(.system(size: 12, design: .rounded)).disabled(!preparing)
            HStack {
                Text("\(game.available(recipe)) portions ready").font(.system(size: 11, design: .rounded))
                Spacer()
                Button { store.game.menu[index].price = max(1, item.price - 1); store.save() } label: { Image(systemName: "minus") }
                    .buttonStyle(CozyButtonStyle()).accessibilityLabel("Lower \(recipe.name) price")
                Text("\(item.price)").font(.system(size: 14, weight: .bold, design: .rounded)).frame(minWidth: 22)
                Button { store.game.menu[index].price = min(50, item.price + 1); store.save() } label: { Image(systemName: "plus") }
                    .buttonStyle(CozyButtonStyle()).accessibilityLabel("Raise \(recipe.name) price")
            }.disabled(!preparing)
        }
    }

    // MARK: Recipe book

    @ViewBuilder private var bookPage: some View {
        let mastered = game.discoveredRecipes.filter { game.mastery(of: $0.id) == .mastered }.count
        Text("\(game.discoveredRecipes.count) of \(Recipe.all.count) pages · \(mastered) mastered · \(game.learnedPairings.count) pairings learned")
            .font(.system(size: 12, weight: .bold, design: .rounded))
        Text("Every portion served is practice. Practised recipes earn a coin tip per star, and two practised partners become a pairing guests order together.")
            .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss).fixedSize(horizontal: false, vertical: true)
        filterChips([(.all, "All")] + RecipeChapter.allCases.map { (.chapter($0), $0.rawValue) })
        ForEach(RecipeChapter.allCases, id: \.self) { chapter in
            if filter == .all || filter == .onMenu || filter == .chapter(chapter) {
                chapterSection(chapter)
            }
        }
    }

    @ViewBuilder private func chapterSection(_ chapter: RecipeChapter) -> some View {
        let recipes = Recipe.all.filter { $0.chapter == chapter }
        let found = recipes.filter { game.isDiscovered($0.id) }.count
        HStack {
            Text(chapter.rawValue).font(.system(size: 17, weight: .bold, design: .serif))
            Spacer()
            Text("\(found)/\(recipes.count)").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Color.moss)
        }
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
            ForEach(recipes) { recipe in bookCard(recipe) }
        }
        if let selected, let recipe = recipes.first(where: { $0.id == selected }) { recipePage(recipe) }
    }

    private func bookCard(_ recipe: Recipe) -> some View {
        let known = game.isDiscovered(recipe.id)
        let mastery = game.mastery(of: recipe.id)
        let isSelected = selected == recipe.id
        return Button {
            selected = isSelected ? nil : recipe.id
        } label: {
            VStack(spacing: 3) {
                DishPortrait(recipe: recipe, locked: !known).frame(height: 56)
                Text(known ? displayName(recipe) : recipe.name).font(.system(size: 10, weight: .bold, design: .rounded))
                    .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
                    .foregroundStyle(known ? Color.ink : Color.ink.opacity(0.45))
                if known { MasteryStars(mastery: mastery) } else { Image(systemName: "lock.fill").font(.system(size: 8)).foregroundStyle(Color.ink.opacity(0.4)) }
            }
            .frame(maxWidth: .infinity, minHeight: 104).padding(.vertical, 4)
            .background(isSelected ? Color(hex: "F4E0B6") : Color(hex: "F8EBCF"))
            .overlay(Rectangle().strokeBorder(Color(hex: isSelected ? "BC7250" : "D8C29B"), lineWidth: isSelected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(known ? "\(displayName(recipe)), \(mastery.label)" : "\(recipe.name), not yet discovered. \(game.discoveryHint(recipe))")
        .accessibilityIdentifier("recipe-\(recipe.id)")
    }

    private func recipePage(_ recipe: Recipe) -> some View {
        let index = game.menu.firstIndex { $0.id == recipe.id }
        let known = index != nil
        let mastery = game.mastery(of: recipe.id)
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top, spacing: 10) {
                DishPortrait(recipe: recipe, locked: !known).frame(width: 80, height: 72)
                VStack(alignment: .leading, spacing: 3) {
                    Text(known ? displayName(recipe) : recipe.name).font(.system(size: 17, weight: .bold, design: .serif))
                    Text(recipe.subtitle).font(.system(size: 11, design: .rounded)).fixedSize(horizontal: false, vertical: true)
                    Text("\(recipe.isDrink ? "Drink" : "Food") · \(recipe.price) coins").font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
                    if let season = recipe.season {
                        Badge(text: season == store.season ? "\(season.rawValue) · in season" : "\(season.rawValue) treat")
                    }
                }
            }
            Text(ingredientDescription(recipe)).font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
            if let index {
                HStack(spacing: 6) {
                    MasteryStars(mastery: mastery)
                    Text(mastery.label).font(.system(size: 11, weight: .bold, design: .rounded))
                    Spacer()
                    if mastery.tip > 0 { Text("+\(mastery.tip) tip").font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss) }
                }
                if let next = mastery.next {
                    let start = RecipeMastery.thresholds[mastery.rawValue], goal = RecipeMastery.thresholds[next.rawValue]
                    ProgressView(value: Double(game.practice(of: recipe.id) - start), total: Double(goal - start)).tint(Color.moss)
                    Text("\(game.practice(of: recipe.id)) / \(goal) portions to \(next.label.lowercased())").font(.system(size: 10, design: .rounded))
                } else {
                    Text("The cats could make this with their eyes closed.").font(.system(size: 10, design: .rounded))
                }
                pairings(recipe)
                HStack {
                    let on = game.menu[index].enabled
                    Button(on ? "On the menu" : "Add to menu") { setEnabled(index, !on) }
                        .buttonStyle(CozyButtonStyle(accent: !on)).accessibilityIdentifier("bookMenuToggle")
                    if game.signatureDish == recipe.id {
                        Button("Signature ★") { store.perform { $0.setSignature(nil) } }.buttonStyle(CozyButtonStyle())
                            .accessibilityLabel("Signature dish. Tap to clear")
                    } else {
                        Button("Make signature") { store.perform { $0.setSignature(recipe.id) } }.buttonStyle(CozyButtonStyle())
                            .disabled(mastery < .practised).accessibilityIdentifier("makeSignature")
                    }
                }.disabled(!preparing)
                Text(mastery < .practised ? "Practise it to make it your signature: guests ask for it more and bring extra goodwill." :
                        "A signature dish is ordered more often and brings extra goodwill. One per café.")
                    .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.ink.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
            } else {
                Label(game.discoveryHint(recipe), systemImage: "lock").font(.system(size: 11, design: .rounded))
                Text("One new page arrives each morning as the neighbourhood gets to know you.").font(.system(size: 10, design: .rounded))
            }
        }
        .padding(10).background(Color(hex: "FBF1DC")).overlay(Rectangle().strokeBorder(Color(hex: "BC7250"), lineWidth: 1.5))
        .accessibilityElement(children: .contain).accessibilityIdentifier("recipePage").id("recipePage")
    }

    @ViewBuilder private func pairings(_ recipe: Recipe) -> some View {
        let pairs = RecipePairing.involving(recipe.id)
        if !pairs.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                Text("Pairs well with").font(.system(size: 11, weight: .bold, design: .rounded))
                ForEach(pairs) { pairing in
                    let partner = Recipe.find(pairing.partner(of: recipe.id))
                    let partnerName = partner.map { game.isDiscovered($0.id) ? displayName($0) : "an undiscovered recipe" } ?? ""
                    Label("\(pairing.name): \(partnerName)\(game.isLearned(pairing) ? " · learned" : "")",
                          systemImage: game.isLearned(pairing) ? "heart.fill" : "heart")
                        .font(.system(size: 10, design: .rounded)).foregroundStyle(game.isLearned(pairing) ? Color.clay : Color.ink.opacity(0.7))
                }
            }
        }
    }

    // MARK: Shared pieces

    private func filterChips(_ filters: [(Filter, String)]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(filters, id: \.0) { entry in
                    let option = entry.0
                    Button(entry.1) {
                        filter = option
                        keptOnScreen = []
                    }
                    .buttonStyle(CozyButtonStyle(accent: filter == option))
                    .accessibilityAddTraits(filter == option ? .isSelected : [])
                }
            }
        }
    }

    /// Switching a recipe off keeps it visible under "On the menu" until the filter changes.
    private func setEnabled(_ index: Int, _ enabled: Bool) {
        guard preparing, game.menu.indices.contains(index) else { return }
        keptOnScreen.insert(game.menu[index].id)
        store.game.menu[index].enabled = enabled
        store.save()
    }
    private func displayName(_ recipe: Recipe) -> String { game.menu.first { $0.id == recipe.id }?.name ?? recipe.name }
    private func ingredientDescription(_ recipe: Recipe) -> String {
        recipe.ingredients.sorted { $0.key < $1.key }
            .map { entry in "\(entry.value) \(Ingredient.all.first { $0.id == entry.key }?.name.lowercased() ?? entry.key)" }
            .joined(separator: " · ")
    }
}

struct MasteryStars: View {
    let mastery: RecipeMastery
    var body: some View {
        HStack(spacing: 1) {
            ForEach(1...3, id: \.self) { star in
                Image(systemName: star <= mastery.stars ? "star.fill" : "star").font(.system(size: 8))
            }
        }
        .foregroundStyle(Color.clay)
        .accessibilityElement().accessibilityLabel("\(mastery.stars) of 3 stars")
    }
}

private struct Badge: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 9, weight: .bold, design: .rounded))
            .padding(.horizontal, 5).padding(.vertical, 2)
            .foregroundStyle(Color.paper).background(Color.clay)
    }
}
