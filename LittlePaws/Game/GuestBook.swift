import SwiftUI

struct ServiceAdvice: View {
    let ledger: ServiceLedger
    let planning: Bool

    var body: some View {
        if ledger.short > 0 {
            let names = Ingredient.all.filter { ledger.shortages[$0.id] != nil }.map { $0.name.lowercased() }
            if !planning, let item = ledger.items.values.filter({ $0.unavailable > 0 }).sorted(by: { $0.id < $1.id }).first {
                Text("“I came for \(item.name), but you’d run out.”").italic()
            }
            Text("\(ledger.short) short of stock · Check \(names.joined(separator: ", ")) in Pantry → Forecast.")
        }
        if ledger.pricedOut > 0 {
            if !planning { Text("“A little more than I’d saved for a treat.”").italic() }
            ForEach(ledger.items.values.filter { $0.declined > 0 }.sorted { $0.id < $1.id }) { item in
                if let recipe = Recipe.all.first(where: { $0.id == item.id }) {
                    Text("\(item.declined) passed on \(item.name) · Try \(recipe.fairLimit) coins or less in Menu.")
                }
            }
        }
        if ledger.busy > 0 {
            if !planning { Text("“Such a long queue today. I’ll pop back later.”").italic() }
            Text("\(ledger.busy) beyond the team’s pace · Try a rested helper, lessons in Cats or equipment in Pantry.")
        }
        if ledger.full > 0 {
            if !planning { Text("“Every table had someone at it!”").italic() }
            Text("\(ledger.full) without a seat · Add a table in Decorate. Each pair of seats fits one order.")
        }
    }
}

struct EveningBook<Summary: View, Actions: View>: View {
    let game: GameState
    @ViewBuilder let summary: Summary
    @ViewBuilder let actions: Actions
    @State private var page = 0

    var body: some View {
        VStack(spacing: 6) {
            Picker("Evening report", selection: $page) {
                Text("Day").tag(0)
                Text("Reviews").tag(1)
                Text("Week").tag(2)
            }.pickerStyle(.segmented)
            ScrollView {
                if page == 0 { summary }
                else { ReportDetails(game: game, weekly: page == 2) }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                actions.frame(maxWidth: .infinity).padding(.top, 6).background(Color.paper)
            }
            .id(page)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .frame(maxWidth: 480, maxHeight: 324)
        .background(Color.paper).overlay(Rectangle().strokeBorder(Color(hex: "B9A17B"), lineWidth: 3))
        .foregroundStyle(Color.ink).font(.system(size: 12, design: .rounded)).padding(10)
    }
}

struct GuestBook: View {
    let game: GameState
    @State private var weekly = false
    var body: some View {
        Picker("Café reports", selection: $weekly) {
            Text("Guest book").tag(false)
            Text("Week").tag(true)
        }.pickerStyle(.segmented)
        ReportDetails(game: game, weekly: weekly)
    }
}

private struct ReportDetails: View {
    let game: GameState
    let weekly: Bool
    @State private var selectedWeek: Int?
    var body: some View {
        let weeks = game.weeks
        let report = game.phase == .review ? game.report : game.history.last
        VStack(alignment: .leading, spacing: 8) {
            if weekly, let week = weeks.first(where: { $0.id == selectedWeek }) ?? weeks.first {
                Picker("Week", selection: Binding(get: { week.id }, set: { selectedWeek = $0 })) {
                    ForEach(weeks) { group in
                        Text("Week \(group.id) · Days \(group.days.first?.day ?? 0)–\(group.days.last?.day ?? 0)").tag(group.id)
                    }
                }.tint(Color.moss)
                Text("\(week.total(\.served)) served · \(week.total(\.missed)) missed · \(week.total(\.waste)) composted overnight")
                Text("Sales \(week.revenue) · Costs \(week.costs) · Support & gifts \(week.support)")
                Text("Purse change here · \(week.net) coins").bold().accessibilityIdentifier("weekBalance")
                Text("Pay \(week.total(\.wages)) · Upkeep \(week.total(\.upkeep)) · Stock \(week.total(\.supplies))")
                Text("Investments \(week.total(\.investments)) · Notices \(week.total(\.publicity))")
                ForEach(week.days, id: \.day) { day in
                    HStack {
                        Text("Day \(day.day)")
                        Spacer()
                        Text("\(day.served) served")
                        Spacer()
                        Text("\(day.net) coins")
                    }
                }
                Text("Shared rewards appear at the original café. Compost is counted the following morning.").foregroundStyle(Color.moss)
            } else if let report, let ledger = report.service {
                Text("Guest book").font(.system(size: 17, weight: .bold, design: .serif))
                if let favourite = ledger.bestsellers.first {
                    Text("“I’d come back for \(favourite.name)!”").italic()
                }
                ServiceAdvice(ledger: ledger, planning: false)
                RushStrip(ledger: ledger)
                Text("Day \(report.day) · Bestsellers").font(.system(size: 16, weight: .bold, design: .serif))
                ForEach(ledger.bestsellers) { line in
                    HStack {
                        Text("\(line.sold) × \(line.name)")
                        Spacer()
                        Text("\(line.revenue) coins · \(line.margin) margin")
                    }
                }
                Text("Margin subtracts the value of ingredients used, including artisan batches. The cash balance counts purchases when you pay.").foregroundStyle(Color.moss)
            } else {
                Text("No guest notes for this day. See Week for the accounts.")
            }
        }.font(.system(size: 12, design: .rounded)).monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
