import SwiftUI

struct MenuPanel: View {
    @Bindable var store: GameStore
    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            Text("Little treats, made with care. Prices and recipes can be changed before opening.").font(.system(size:11,design:.rounded))
            ForEach(store.game.menu.indices,id:\.self) { index in
                let item = store.game.menu[index]
                let recipe = Recipe.all.first { $0.id == item.id }!
                VStack(alignment:.leading,spacing:7) {
                    HStack {
                        Toggle(isOn:$store.game.menu[index].enabled) {
                            Text(item.name).font(.system(size:14,weight:.bold,design:.serif))
                        }.tint(Color.moss).disabled(store.game.phase != .preparation)
                    }
                    Text(ingredientDescription(recipe)).font(.system(size:10,design:.rounded)).foregroundStyle(Color.moss)
                    TextField("Recipe name",text:$store.game.menu[index].name).textFieldStyle(.roundedBorder).font(.system(size:12,design:.rounded)).disabled(store.game.phase != .preparation)
                    HStack {
                        Text("\(store.game.available(recipe)) portions ready").font(.system(size:11,design:.rounded))
                        Spacer()
                        Button { store.game.menu[index].price = max(1,item.price-1); store.save() } label:{Image(systemName:"minus")}.buttonStyle(CozyButtonStyle()).accessibilityLabel("Lower \(recipe.name) price")
                        Text("\(item.price)").font(.system(size:14,weight:.bold,design:.rounded)).frame(minWidth:22)
                        Button { store.game.menu[index].price = min(50,item.price+1); store.save() } label:{Image(systemName:"plus")}.buttonStyle(CozyButtonStyle()).accessibilityLabel("Raise \(recipe.name) price")
                    }.disabled(store.game.phase != .preparation)
                }
                Divider()
            }
            ForEach(Recipe.all.filter { $0.unlock > store.game.level }) { recipe in
                Label("\(recipe.name) · Level \(recipe.unlock)",systemImage:"lock").font(.system(size:11,design:.rounded)).foregroundStyle(Color.ink.opacity(0.55))
            }
            Text("New recipes join your menu the next morning. Higher prices may mean fewer orders.").font(.system(size:10,design:.rounded))
        }.onDisappear { store.save() }
    }
    private func ingredientDescription(_ recipe:Recipe) -> String {
        recipe.ingredients.sorted(by:{$0.key<$1.key}).map { entry in "\(entry.value) \(Ingredient.all.first(where:{$0.id == entry.key})?.name.lowercased() ?? entry.key)" }.joined(separator:" · ")
    }
}
struct StaffPanel: View {
    @Bindable var store: GameStore
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            Text("The welcome book").font(.system(size:18,weight:.bold,design:.serif))
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:6),count:4),spacing:8) {
                ForEach(Array(CatStaff.candidates.enumerated()),id:\.element.id) { index, cat in
                    let welcomed = store.neighborhood.welcomedCatIDs.contains(cat.id)
                    let ready = store.neighborhood.recruitmentMessage(for:cat) == nil
                    VStack(spacing:3) {
                        CatPortrait(cat:cat).frame(width:40,height:40)
                        Text("\(index+1) · \(cat.name)").font(.system(size:10,weight:.bold,design:.rounded))
                        Image(systemName:welcomed ? "heart.fill" : ready ? "pawprint.fill" : "lock.fill")
                            .font(.system(size:8)).foregroundStyle(Color.moss)
                    }.frame(maxWidth:.infinity).padding(.vertical,4).background(Color(hex:"E8DDBB"))
                        .accessibilityElement(children:.ignore)
                        .accessibilityLabel("\(index+1). \(cat.name), \(cat.appearance?.description ?? "a little cat"), \(welcomed ? "welcomed" : ready ? "ready to welcome" : "not yet welcomed")")
                        .accessibilityIdentifier("roster-\(cat.id)")
                }
            }
            Text("Your team").font(.system(size:18,weight:.bold,design:.serif))
            Text("Fair pay, favourite jobs, and plenty of rest. Daily payroll: \(store.game.payroll) coins, including paid rest days.").font(.system(size:11,design:.rounded))
            ForEach(store.game.staff.indices,id:\.self) { index in
                let cat = store.game.staff[index]
                VStack(alignment:.leading,spacing:8) {
                    HStack(spacing:10) {
                        CatPortrait(cat:cat).frame(width:49,height:49).background(Color(hex:"E8DDBB"))
                        VStack(alignment:.leading,spacing:3) {
                            Text(cat.name).font(.system(size:18,weight:.bold,design:.serif))
                            Text(cat.personality).font(.system(size:10,design:.rounded))
                            Text("Loves being a \(cat.favorite.lowercased())").font(.system(size:10,design:.rounded)).foregroundStyle(Color.moss)
                        }
                    }
                    HStack {
                        Label("\(cat.morale)% happy",systemImage:"heart.fill")
                        Spacer()
                        Label("\(cat.energy)% rested",systemImage:"leaf.fill")
                    }.font(.system(size:10,design:.rounded)).foregroundStyle(Color.moss)
                    HStack {
                        Picker("Job",selection:$store.game.staff[index].role) { ForEach(["Barista","Baker","Host"] + (cat.id == store.location.managerID ? ["Manager"] : []),id:\.self) { Text($0) } }.tint(Color.moss)
                        Spacer()
                        Toggle("Paid rest",isOn:$store.game.staff[index].resting).font(.system(size:11,design:.rounded)).tint(Color.moss)
                    }
                    HStack {
                        Picker("Fair pay",selection:$store.game.staff[index].payBand) {
                            Text("Fair pay").tag(0); Text("Comfort pay").tag(1); Text("Generous pay").tag(2)
                        }.tint(Color.moss)
                        Text("\(cat.wage)/day").font(.system(size:11,weight:.bold,design:.rounded))
                    }
                    HStack {
                        Picker("Accessory",selection:$store.game.staff[index].accessory) { ForEach(["Bandana","Bow","Chef hat","None"],id:\.self) { Text($0) } }.tint(Color.moss)
                        Spacer()
                        Button("Train · 45") { store.perform { $0.train(cat.id) } }.buttonStyle(CozyButtonStyle()).disabled(cat.skill>=5)
                    }
                    Text("Skill \(cat.skill)/5 · Training improves service and fair pay.").font(.system(size:10,design:.rounded))
                }.disabled(store.game.phase != .preparation)
                Divider()
            }
            Text("New friends").font(.system(size:18,weight:.bold,design:.serif))
            Text("Friends arrive in order as your neighbourhood grows. \(store.neighborhood.goodwill) goodwill so far.")
                .font(.system(size:11,design:.rounded)).foregroundStyle(Color.moss)
            if store.game.staff.count >= 6 {
                Text("This café's team is full. Move a friend through Places or welcome the next cat at another café.")
                    .font(.system(size:11,design:.rounded)).foregroundStyle(Color.moss)
            }
            if store.neighborhood.unassignedCats.isEmpty {
                Text("Everyone is here. Eight friends, one big family.").font(.system(size:12,design:.rounded))
            }
            ForEach(store.neighborhood.unassignedCats) { cat in
                let lockedReason = store.neighborhood.recruitmentMessage(for: cat)
                HStack {
                    CatPortrait(cat:cat).frame(width:48,height:48)
                    VStack(alignment:.leading,spacing:4) {
                        Text(cat.name).bold()
                        Text("\(cat.favorite) · \(cat.wage)/day").font(.system(size:10,design:.rounded))
                        Text(lockedReason ?? "Ready to join your little family")
                            .font(.system(size:10,design:.rounded)).foregroundStyle(Color.moss)
                            .fixedSize(horizontal:false,vertical:true)
                    }
                    Spacer()
                    Button(lockedReason == nil ? "Welcome" : "Locked") { store.hire(cat.id) }
                        .buttonStyle(CozyButtonStyle()).accessibilityIdentifier("welcome-\(cat.id)")
                        .accessibilityLabel("\(lockedReason == nil ? "Welcome" : "Locked") \(cat.name)")
                        .disabled(store.game.phase != .preparation || lockedReason != nil || store.game.staff.count >= 6)
                }
            }
        }.onDisappear { store.save() }
    }
}
struct PantryPanel: View {
    @Bindable var store: GameStore
    @State private var artisan = false
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            Text("\(store.game.stored) / \(store.game.capacity) portions stored · \(store.game.pending) on the way").font(.system(size:12,weight:.bold,design:.rounded))
            ProgressView(value:Double(store.game.stored+store.game.pending),total:Double(store.game.capacity)).tint(Color.moss)
            Picker("Supplier",selection:$artisan) { Text("Acorn Co-op").tag(false); Text("Moss & Meadow").tag(true) }.pickerStyle(.segmented)
            Text(artisan ? "Small-batch pantry · arrives tomorrow · +1 coin per portion · premium ingredients earn extra goodwill." : "Your friendly local co-op · delivers before opening today · everyday prices.").font(.system(size:10,design:.rounded)).foregroundStyle(Color.moss)
            ForEach(Ingredient.all) { ingredient in
                VStack(alignment:.leading,spacing:5) {
                    HStack {
                        Text(ingredient.name).font(.system(size:15,weight:.bold,design:.serif))
                        Spacer()
                        Text("\(store.game.quantity(ingredient.id)) left").font(.system(size:12,weight:.bold,design:.rounded))
                    }
                    if let earliest = store.game.stock.filter({$0.ingredient==ingredient.id && $0.quantity>0}).map(\.expires).min() {
                        Text("Next batch expires in \(earliest-store.game.day) day(s)").font(.system(size:10,design:.rounded))
                    } else { Text("The shelf is empty").font(.system(size:10,design:.rounded)) }
                    HStack {
                        Text("\(ingredient.cost+(artisan ? 1:0)) coins / portion").font(.system(size:10,design:.rounded))
                        Spacer()
                        Button("+5 · \(5*(ingredient.cost+(artisan ? 1:0)))") { store.perform { $0.order(ingredient.id,quantity:5,artisan:artisan) } }.buttonStyle(CozyButtonStyle())
                        Button("+10") { store.perform { $0.order(ingredient.id,quantity:10,artisan:artisan) } }.buttonStyle(CozyButtonStyle())
                    }.disabled(store.game.phase != .preparation)
                }
                Divider()
            }
            if !store.game.deliveries.isEmpty {
                Text("On the way").font(.system(size:16,weight:.bold,design:.serif))
                ForEach(store.game.deliveries) { delivery in Text("\(delivery.quantity) \(Ingredient.all.first(where:{$0.id==delivery.ingredient})?.name ?? delivery.ingredient) · Day \(delivery.arrival)").font(.system(size:11,design:.rounded)) }
            }
        }
    }
}
struct DecorPanel: View {
    @Bindable var store: GameStore
    @State private var category: DecorCategory = .lamps
    @State private var collectionOnly = false
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            Text("Make it feel like you. Bought pieces stay yours; storing and rearranging are free.").font(.system(size:11,design:.rounded))
            HStack {
                Picker("Category",selection:$category) { ForEach(DecorCategory.allCases,id:\.self) { Text($0.rawValue) } }.tint(Color.moss)
                Spacer()
                Toggle("Owned",isOn:$collectionOnly).font(.system(size:11,design:.rounded)).tint(Color.moss)
            }
            HStack {
                Button(store.removing ? "Stop storing" : "Store a piece") { store.removing.toggle(); store.selectedFurniture = nil }.buttonStyle(CozyButtonStyle())
                Text("\(Furniture.all.count) pieces to discover").font(.system(size:10,design:.rounded))
            }
            Text("Reading nooks: \(store.game.readingNooks.count) of \(GameState.maxReaders). A comfy chair beside a lamp invites a reader to stay with a book and a warm drink.")
                .font(.system(size:10,design:.rounded)).accessibilityIdentifier("readingNookHint")
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:8) {
                ForEach(Furniture.all.filter { $0.category==category && (!collectionOnly || store.game.owned[$0.id,default:0]>0) }) { item in
                    VStack(spacing:3) {
                        FurniturePortrait(item:item).frame(height:50)
                        Text(item.name).font(.system(size:12,weight:.bold,design:.serif)).lineLimit(1)
                        if item.isComfy { Text("Comfy · reading nook by a lamp").font(.system(size:9,weight:.semibold,design:.rounded)).foregroundStyle(Color.moss) }
                        if item.category == .lamps { Text("Lights the tiles around it").font(.system(size:9,weight:.semibold,design:.rounded)).foregroundStyle(Color.moss) }
                        Text("\(item.price) coins · \(store.game.owned[item.id,default:0]) stored").font(.system(size:9,design:.rounded))
                        if store.game.owned[item.id,default:0]>0 {
                            Button("Place") { store.selectedFurniture=item.id; store.removing=false }.buttonStyle(CozyButtonStyle(accent:true)).accessibilityLabel("Place \(item.name) \(item.category.rawValue)")
                        } else {
                            Button("Buy") {
                                let old = store.game.owned[item.id,default:0]
                                store.perform { $0.buy(item.id) }
                                if store.game.owned[item.id,default:0]>old { store.selectedFurniture=item.id; store.removing=false }
                            }.buttonStyle(CozyButtonStyle()).accessibilityLabel("Buy \(item.name) \(item.category.rawValue)")
                        }
                    }.padding(6).frame(maxWidth:.infinity).background(Color(hex:"EEE3C8"))
                }
            }
            Text("Floors & walls").font(.system(size:18,weight:.bold,design:.serif))
            Text("All finishes are included. Try as many as you like.").font(.system(size:10,design:.rounded))
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:6) {
                ForEach(FloorStyle.all) { floor in
                    Button { store.game.floorID=floor.id; store.save() } label: {
                        HStack(spacing:5) {
                            Rectangle().fill(Color(hex:floor.dark)).frame(width:18,height:18)
                            Text(floor.name).font(.system(size:10,weight:.semibold,design:.rounded))
                            if store.game.floorID==floor.id { Image(systemName:"checkmark").font(.system(size:9)) }
                        }.frame(maxWidth:.infinity,minHeight:36).background(Color(hex:floor.light))
                    }.buttonStyle(.plain).accessibilityLabel("Use \(floor.name) floor").accessibilityValue(store.game.floorID == floor.id ? "Selected" : "Not selected")
                }
            }
            Picker("Wallpaper",selection:$store.game.wallpaper) { ForEach(["Buttermilk","Rose linen","Sage stripe","Blue mist"],id:\.self) { Text($0) } }.tint(Color.moss)
        }.disabled(store.game.phase != .preparation).onDisappear { store.save() }
    }
}
struct JournalPanel: View {
    @Bindable var store: GameStore
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            VStack(alignment: .leading, spacing: 5) {
                Text("\(store.location.regularName), our regular").font(.system(size:18,weight:.bold,design:.serif))
                Text("\(store.location.friendship) · \(store.location.regularVisits) lovely visits").font(.system(size:11,design:.rounded)).foregroundStyle(Color.moss)
                Text(store.location.regularGiftGiven ? "A little drawing, a favourite seat, a place to belong." : "Keep welcoming your neighbours. Friendships grow a little every day.").font(.system(size:11,design:.rounded))
            }
            Text("A growing neighbourhood").font(.system(size:18,weight:.bold,design:.serif))
            Text("Level \(store.game.level) · \(store.game.reputation) goodwill").font(.system(size:12,weight:.bold,design:.rounded))
            ProgressView(value:Double(store.game.reputation%12),total:12).tint(Color.moss)
            Text("Every welcome helps your café grow. Recipes unlock as neighbours get to know you.").font(.system(size:11,design:.rounded))
            if let event = store.game.event {
                Text(event.title).font(.system(size:17,weight:.bold,design:.serif))
                Text(event.body).font(.system(size:11,design:.rounded))
                Button(event.action) { store.game.resolveEvent(); store.save() }.buttonStyle(CozyButtonStyle(accent:true))
            }
            ForEach(Array(store.game.journal.enumerated()),id:\.offset) { entry in
                Text(entry.element).font(.system(size:12,design:.rounded)).lineSpacing(3)
                Divider()
            }
            if !store.game.history.isEmpty {
                Text("Past days").font(.system(size:18,weight:.bold,design:.serif))
                ForEach(store.game.history.reversed(),id:\.day) { report in
                    Text("Day \(report.day): \(report.served) visits · \(report.profit) balance · \(report.waste) composted").font(.system(size:11,design:.rounded))
                }
            }
        }
    }
}
struct CafeSettingsPanel: View {
    @Bindable var store: GameStore
    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            Text("A place of your own").font(.system(size:20,weight:.bold,design:.serif))
            Text("Your café's name").font(.system(size:11,weight:.bold,design:.rounded))
            TextField("Café name",text:$store.game.cafeName).textFieldStyle(.roundedBorder).accessibilityIdentifier("cafeName")
                .onChange(of:store.game.cafeName) { _,value in store.game.cafeName=String(value.prefix(24)); store.save() }
            Text("Sign colour").font(.system(size:11,weight:.bold,design:.rounded))
            HStack(spacing:8) {
                ForEach(["7F9275","B77F73","8F9FA9","B99B63","A08BA5"],id:\.self) { color in
                    Button { store.game.signColor=color; store.save() } label: {
                        Rectangle().fill(Color(hex:color)).frame(width:36,height:36).overlay { if store.game.signColor==color { Image(systemName:"checkmark").foregroundStyle(Color.paper) } }
                    }.buttonStyle(.plain).accessibilityLabel("Sign colour \(color)")
                }
            }
            Divider()
            Text("Your café waits for you").font(.system(size:17,weight:.bold,design:.serif))
            Text("Everything saves automatically on this device. Time stops when you leave. No accounts, adverts, or paid currency.").font(.system(size:12,design:.rounded)).lineSpacing(3)
            Text("How to play").font(.system(size:17,weight:.bold,design:.serif))
            Text("1. Choose treats in Menu.\n2. Order ingredients in Pantry.\n3. Give your cats a job and time to rest.\n4. Decorate, then open your door.\n5. Pause whenever you like. Review the day and start fresh.").font(.system(size:11,design:.rounded)).lineSpacing(5)
            Text("Little Paws\nThree cafés to make your own. Find new places, promote cat managers, and set their policies in Places.").font(.system(size:10,design:.rounded)).foregroundStyle(Color.moss)
        }.onDisappear { store.save() }
    }
}
