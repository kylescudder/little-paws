import SwiftUI

struct PlacesPanel: View {
    @Bindable var store: GameStore
    var openVillage: () -> Void = {}
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VillageLink(store: store, open: openVillage)
            Text("Our neighbourhood").font(.system(size: 21, weight: .bold, design: .serif))
            Text("\(store.neighborhood.locations.count) cafés · \(store.neighborhood.goodwill) goodwill · one shared purse").font(.system(size: 11, weight: .semibold, design: .rounded))
            Text("Visit any time. Managers keep their cafés running while you play; everything pauses when you leave.").font(.system(size: 11, design: .rounded))
            ForEach(store.neighborhood.locations) { cafe in
                PaperBox {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: cafe.id == "bookshop" ? "books.vertical" : cafe.id == "garden" ? "leaf" : "house")
                            Text(cafe.state.cafeName).font(.system(size: 16, weight: .bold, design: .serif))
                        }
                        Text("\(cafe.state.staff.count) helping paws · \(cafe.state.seats) seats").font(.system(size: 11, design: .rounded))
                        Text(cafe.managerName.map { "\($0) manages this café" } ?? "You look after this café").font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
                        if store.neighborhood.phase == .service {
                            Text(cafe.operating ? "Open · \(cafe.state.report.served) visits today" : "Paid rest day · appoint a manager to open from afar").font(.system(size: 10, design: .rounded))
                        }
                        if cafe.id == store.neighborhood.activeID {
                            Label("You're here", systemImage: "checkmark").font(.system(size: 11, weight: .bold, design: .rounded))
                        } else {
                            Button("Visit \(cafe.state.cafeName)") { store.visit(cafe.id) }.buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("visit-\(cafe.id)")
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            if store.neighborhood.locations.count < 3 {
                Text("A new little corner").font(.system(size: 19, weight: .bold, design: .serif))
                ForEach(CafeSite.all.filter { site in !store.neighborhood.locations.contains(where: { $0.id == site.id }) }) { site in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(site.name).font(.system(size: 16, weight: .bold, design: .serif))
                        Text(site.description).font(.system(size: 11, design: .rounded))
                        Text("\(site.price) coins · \(site.goodwill) goodwill · up to two new friends included").font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
                        Button("Open \(site.name)") { store.manage { $0.expand(site.id) } }.buttonStyle(CozyButtonStyle(accent: true))
                            .disabled(store.neighborhood.phase != .preparation)
                            .accessibilityIdentifier("expand-\(site.id)")
                    }
                    Divider()
                }
            }
            if store.neighborhood.locations.count > 1 { transfers }
            Text("Neighbourhood milestones").font(.system(size: 18, weight: .bold, design: .serif))
            Text("A week of welcomes: 150 coins\nThree cafés: 250 coins\nA trusted manager in each: 300 coins").font(.system(size: 11, design: .rounded)).lineSpacing(5)
            Text("Rewards arrive once, at closing. Afterwards, keep decorating and playing for as long as you like. The achievement book on the map keeps collecting stamps.").font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
        }
    }
    private var transfers: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A change of scenery").font(.system(size: 18, weight: .bold, design: .serif))
            Text("Move a friend to another café. Their skills, pay, and favourite accessories come too.").font(.system(size: 11, design: .rounded))
            ForEach(store.game.staff) { cat in
                HStack {
                    Text(cat.name).font(.system(size: 12, weight: .bold, design: .rounded))
                    Spacer()
                    Menu("Move to…") {
                        ForEach(store.neighborhood.locations.filter { $0.id != store.neighborhood.activeID }) { destination in
                            Button(destination.state.cafeName) { store.manage { $0.transfer(cat.id, to: destination.id) } }
                        }
                    }.tint(Color.moss).frame(minHeight: 36)
                }
            }
        }.disabled(store.neighborhood.phase != .preparation)
    }
}

struct ManagerPanel: View {
    @Bindable var store: GameStore
    private var policy: Binding<ManagerPolicy> {
        Binding(get: { store.location.policy }, set: { store.neighborhood.locations[store.neighborhood.activeIndex].policy = $0; store.save() })
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("A trusted pair of paws").font(.system(size: 20, weight: .bold, design: .serif))
            if let name = store.location.managerName {
                Label("\(name), café manager", systemImage: "heart.text.square").font(.system(size: 14, weight: .bold, design: .rounded)).accessibilityIdentifier("managerName")
                Text("Switch off any policy to use your own plan. You can change jobs, rest days, supplies, and pay before opening.").font(.system(size: 11, design: .rounded))
                Toggle("Delegate the morning", isOn: policy.enabled).accessibilityIdentifier("delegateMorning")
                Toggle("Keep ingredients stocked", isOn: policy.orderStock)
                Toggle("Arrange paid rest", isOn: policy.arrangeRest)
                Toggle("Assign favourite jobs", isOn: policy.assignJobs)
                Toggle("Open while I visit elsewhere", isOn: policy.openAutomatically)
                Toggle("Prefer artisan deliveries", isOn: policy.premiumSupplier)
                Stepper("Daily supply budget: \(store.location.policy.dailyBudget)", value: policy.dailyBudget, in: 0...400, step: 20)
                if !store.location.policy.premiumSupplier {
                    Toggle("Order for today’s forecast", isOn: Binding(
                        get: { store.location.policy.ordersForToday },
                        set: { policy.wrappedValue.useForecast = $0 }
                    )).accessibilityIdentifier("managerForecast")
                }
                if store.location.policy.ordersForToday {
                    Text("The co-op fills today’s gaps within the remaining daily budget. Tomorrow’s deliveries reserve space.").font(.system(size: 10, design: .rounded))
                } else {
                    Stepper("Target per ingredient: \(store.location.policy.stockTarget)", value: policy.stockTarget, in: 5...25)
                    Text("The budget is a daily spending cap, shared by every checklist run. Incoming deliveries count towards targets; only ingredients on the menu are ordered.").font(.system(size: 10, design: .rounded))
                }
                Button("Run morning checklist") {
                    store.neighborhood.prepareManager(at: store.neighborhood.activeIndex)
                    store.save()
                }.buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("managerChecklist")
                Button("Let \(name) step down") { store.neighborhood.stepDown(); store.save() }.buttonStyle(CozyButtonStyle())
            } else {
                Text("Train a cat to skill 2, then offer them a manager's notebook. They get comfort pay and can take care of routine decisions.").font(.system(size: 11, design: .rounded))
                ForEach(store.game.staff) { cat in
                    HStack {
                        CatPortrait(cat: cat).frame(width: 33, height: 35)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cat.name).font(.system(size: 13, weight: .bold, design: .serif))
                            Text("Skill \(cat.skill)/5").font(.system(size: 10, design: .rounded))
                        }
                        Spacer()
                        if cat.skill < 2 {
                            Button("Train · 45") { store.perform { $0.train(cat.id) } }.buttonStyle(CozyButtonStyle()).accessibilityIdentifier("manager-train-\(cat.id)")
                        } else {
                            Button("Promote · 60") { store.manage { $0.promote(cat.id) } }.buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("promote-\(cat.id)")
                        }
                    }
                }
            }
        }.font(.system(size: 11, design: .rounded)).tint(Color.moss)
            .disabled(store.neighborhood.phase != .preparation)
        if let report = store.location.managerReport {
            VStack(alignment: .leading, spacing: 5) {
                Text("Manager's notebook · Day \(report.day)").font(.system(size: 15, weight: .bold, design: .serif))
                ForEach(Array(report.notes.enumerated()), id: \.offset) { entry in Text(entry.element).font(.system(size: 11, design: .rounded)) }
            }.accessibilityIdentifier("managerReport")
        }
    }
}
