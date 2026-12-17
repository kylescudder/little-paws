import SwiftUI

struct MainMenu: View {
    let store: GameStore
    let enter: () -> Void
    private enum Page { case menu, guide, credits, slots }
    @State private var page = Page.menu

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let unit = min(size.width / 288, size.height / 150)
            ZStack {
                Storefront(unit: unit)
                    .accessibilityHidden(page != .menu)
                if page != .menu { Color.ink.opacity(0.55) }
                switch page {
                case .menu:
                    actions(unit: unit)
                        .position(x: size.width / 2, y: size.height / 2 + 30 * unit)
                    Button { page = .slots } label: { Label("Save slots", systemImage: "square.stack.fill") }
                        .buttonStyle(MenuButton(unit: unit, primary: false))
                        .position(x: size.width - max(135, 57 * unit), y: size.height - max(36, 16 * unit))
                case .slots:
                    SaveSlotsView(store: store, enter: enter) { page = .menu }
                        .frame(width: min(size.width - 116, 740))
                case .guide:
                    guide
                case .credits:
                    CatCredits { page = .menu }
                        .frame(width: min(size.width - 136, size.height * 1.64, 960),
                               height: min(size.height - 36, 632))
                }
            }
        }
        .ignoresSafeArea()
    }

    private func actions(unit: CGFloat) -> some View {
        let title = store.hasStarted ? "Continue" : "Start"
        let detail = store.saveWarning != nil ? "Choose Save slots" : "Day \(store.game.day) · \(store.game.cafeName)"
        return VStack(spacing: 3.5 * unit) {
            Button(action: enter) {
                VStack(spacing: unit) {
                    Label(title, systemImage: "play.fill")
                        .font(.system(size: 8 * unit, weight: .heavy, design: .rounded))
                    if store.hasStarted || store.saveWarning != nil {
                        Text(detail).font(.system(size: 5 * unit, weight: .semibold, design: .rounded))
                            .lineLimit(1).minimumScaleFactor(0.75)
                            .padding(.horizontal, 5 * unit)
                    }
                }.frame(width: 89 * unit, height: 26 * unit)
            }
            .buttonStyle(MenuButton(unit: unit, primary: true))
            .disabled(store.saveWarning != nil)
            .accessibilityLabel(title)
            .accessibilityValue(store.hasStarted || store.saveWarning != nil ? detail : "")
            .accessibilityIdentifier("enterCafe")

            Group {
                Button { page = .guide } label: { Label("How to play", systemImage: "book.fill") }
                Button { page = .credits } label: { Label("Credits", systemImage: "pawprint.fill") }
            }.buttonStyle(MenuButton(unit: unit, primary: false))
        }
    }

    private var guide: some View {
        VStack(spacing: 14) {
            Label("How to play", systemImage: "pawprint.fill")
                .font(.system(size: 24, weight: .bold, design: .serif))
            CafeGuide().font(.system(size: 15, weight: .medium, design: .rounded)).lineSpacing(7)
            Button("Back to menu") { page = .menu }
                .buttonStyle(CozyButtonStyle(accent: true)).clipShape(RoundedRectangle(cornerRadius: 9))
        }
        .foregroundStyle(Color.ink)
        .padding(22).floatingPaper(radius: 16)
        .accessibilityAction(.escape) { page = .menu }
    }
}

private struct MenuButton: ButtonStyle {
    let unit: CGFloat
    let primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 4 * unit)
        let depth = configuration.isPressed ? 0 : 1.6 * unit
        configuration.label
            .font(.system(size: 6 * unit, weight: .bold, design: .rounded))
            .frame(width: primary ? nil : 78 * unit, height: primary ? nil : max(44, 18 * unit))
            .foregroundStyle(primary ? Color(hex: "FFF6DA") : Color.ink)
            .background {
                shape.fill(Color(hex: "4D2A21")).offset(y: depth)
                shape.fill(primary ? Color(hex: "426957") : Color.paper)
                shape.inset(by: 1.3 * unit)
                    .strokeBorder(primary ? Color(hex: "84A07A") : Color(hex: "E5AE6F"), lineWidth: 0.6 * unit)
                shape.strokeBorder(Color(hex: "4D2A21"), lineWidth: unit)
            }
            .offset(y: configuration.isPressed ? 1.6 * unit : 0)
    }
}
