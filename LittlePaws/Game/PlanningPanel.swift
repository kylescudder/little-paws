import SwiftUI

struct PlanningPanel: View {
    let store: GameStore
    var body: some View {
        let game = store.game
        let planning = game.phase == .preparation
        let plan = game.forecast(booking: store.location.booking)
        let report = plan.report
        VStack(alignment: .leading, spacing: 10) {
            if let ledger = report.service {
                Text(planning ? "\(report.served) likely sales · \(report.missed) at risk" : "\(Rush(tick: game.tick).rawValue) · \(report.served) served")
                    .font(.system(size: 17, weight: .bold, design: .serif)).accessibilityIdentifier("servicePrediction")
                if planning && !plan.basket.isEmpty {
                    Text("Acorn Co-op · \(basket(plan.basket))").bold()
                    Button("Top up today · \(plan.cost) coins") { store.perform { $0.fillPantry(booking: store.location.booking) } }
                        .buttonStyle(CozyButtonStyle(accent: true)).accessibilityIdentifier("stockSuggestion")
                }
                RushStrip(ledger: ledger)
                if planning {
                    Text("With today’s shelves and shift · \(report.revenue) coins in sales")
                    if store.location.managerName != nil && store.location.policy.enabled {
                        Text("Before manager changes. Run the checklist in Manager to include rest and deliveries.")
                    }
                    if plan.basket.isEmpty && !plan.limited {
                        Label("Stock covers this shift.", systemImage: "checkmark.circle.fill").bold()
                    }
                    if plan.limited {
                        Text("Space or coins limit this basket. Try a smaller menu or a bigger fridge.")
                    }
                }
                ServiceAdvice(ledger: ledger, planning: planning)
                Text(Crowd.allCases.filter { ledger.crowds[$0.rawValue] != nil }.map { "\(ledger.crowds[$0.rawValue, default: 0]) \($0.rawValue.lowercased())" }.joined(separator: " · "))
                    .foregroundStyle(Color.moss)
                if planning {
                    Divider()
                    notices
                    Divider()
                    Text("Portions for the shift").font(.system(size: 16, weight: .bold, design: .serif))
                    ForEach(Ingredient.all.filter { plan.needs[$0.id] != nil }) { ingredient in
                        HStack {
                            Text(ingredient.name)
                            Spacer()
                            Text("\(game.quantity(ingredient.id)) here · \(plan.needs[ingredient.id, default: 0]) needed")
                        }
                    }
                    Text("Tomorrow’s deliveries reserve space today. Readers may ask for a different drink if their favourite runs out.")
                }
            } else {
                Text(planning ? "Choose a treat in Menu and give at least one cat a shift to see demand." : "No service breakdown today.")
            }
        }.font(.system(size: 12, design: .rounded)).fixedSize(horizontal: false, vertical: true)
    }

    private func basket(_ order: [String: Int]) -> String {
        Ingredient.all.compactMap { ingredient in
            order[ingredient.id].map { "\(ingredient.name) ×\($0)" }
        }.joined(separator: " · ")
    }

    @ViewBuilder private var notices: some View {
        if let notice = store.game.report.notice {
            Label("\(notice.rawValue) notice posted · 6 extra guests", systemImage: "pin.fill").bold()
        } else {
            Text("Neighbourhood noticeboard").font(.system(size: 16, weight: .bold, design: .serif))
            Text("Invite six more guests today for \(DayReport.noticePrice) coins. Pick one sitting, then check your shelves.")
            HStack(spacing: 5) {
                ForEach(Rush.allCases, id: \.self) { period in
                    Button(period.rawValue) { store.perform { $0.postNotice(period) } }
                        .buttonStyle(CozyButtonStyle()).accessibilityIdentifier("notice-\(period.rawValue)")
                }
            }
        }
    }
}

struct RushStrip: View {
    let ledger: ServiceLedger
    var body: some View {
        HStack(spacing: 6) {
            ForEach(Rush.allCases, id: \.self) { period in
                let count = ledger.periods[period.rawValue] ?? RushCount()
                VStack(alignment: .leading, spacing: 4) {
                    Text(period.rawValue).bold()
                    Text("\(count.visitors) guests")
                    ProgressView(value: Double(count.served), total: Double(max(1, count.visitors))).tint(Color(hex: "557452"))
                    Text("\(count.served) served").foregroundStyle(Color.moss)
                }.padding(7).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(hex: "F2DFB9"), in: RoundedRectangle(cornerRadius: 7))
                    .accessibilityElement(children: .combine)
            }
        }.font(.system(size: 11, design: .rounded))
    }
}

struct KitchenPanel: View {
    let store: GameStore
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Appliance.allCases, id: \.self) { item in
                HStack {
                    Text(item.title).font(.system(size: 15, weight: .bold, design: .serif))
                    Spacer()
                    if store.game.equipment?.contains(item) == true {
                        Text("Fitted").bold().foregroundStyle(Color.moss)
                    } else {
                        Button("Fit · \(item.price)") { store.perform { $0.upgrade(item) } }
                            .buttonStyle(CozyButtonStyle()).accessibilityIdentifier("upgrade-\(item.rawValue)")
                            .disabled(store.game.phase != .preparation)
                    }
                }
                Text(item.benefit)
                Divider()
            }
            Text("Upgrades stay at this café. Each pair of seats fits one order in a group.")
        }.font(.system(size: 12, design: .rounded))
    }
}

struct CraftLessons: View {
    let store: GameStore
    let cat: CatStaff
    var body: some View {
        DisclosureGroup("Lessons · \(cat.lessonPoints) available") {
            VStack(alignment: .leading, spacing: 8) {
                Text("Training earns one lesson. Choose up to four across these paths. Lessons apply on shift.")
                ForEach(Craft.allCases, id: \.self) { craft in
                    let rank = cat.rank(craft)
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(craft.rawValue).bold()
                            ForEach(1...2, id: \.self) { step in
                                Label(craft.lesson(step), systemImage: step <= rank ? "checkmark.circle.fill" : "\(step).circle")
                            }
                        }
                        Spacer()
                        if rank < 2 {
                            Button("Learn") { store.perform { $0.specialise(cat.id, in: craft) } }
                                .buttonStyle(CozyButtonStyle(accent: cat.lessonPoints > 0))
                                .disabled(cat.lessonPoints == 0)
                                .accessibilityLabel("Learn \(craft.rawValue) \(rank + 1) with \(cat.name)")
                        }
                    }
                }
            }.padding(.vertical, 6)
        }.tint(Color.moss).font(.system(size: 11, design: .rounded))
    }
}
