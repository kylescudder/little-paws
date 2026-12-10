import SwiftUI

extension Color {
    init(hex: String) {
        let value = UInt64(hex, radix: 16) ?? 0
        self.init(.sRGB, red: Double((value >> 16) & 255) / 255, green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255, opacity: 1)
    }
    static let ink = Color(hex: "514538")
    static let paper = Color(hex: "FFF5DE")
    static let moss = Color(hex: "697E62")
    static let clay = Color(hex: "B66F54")
}
struct CozyButtonStyle: ButtonStyle {
    var accent = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .padding(.horizontal, 12).frame(minHeight: 40)
            .foregroundStyle(accent ? Color.paper : Color.ink)
            .background(accent ? Color.moss : Color(hex: "EADFBC"))
            .overlay(Rectangle().strokeBorder(Color.ink.opacity(0.22), lineWidth: 1.5))
            .offset(y: configuration.isPressed ? 2 : 0)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
struct PaperBox<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(12).background(Color.paper)
            .overlay(Rectangle().strokeBorder(Color(hex: "D3BD94"), lineWidth: 2))
    }
}
struct PanelTitle: View {
    var title: String
    var subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 23, weight: .bold, design: .serif))
            Text(subtitle).font(.system(size: 11, design: .rounded)).foregroundStyle(Color.ink.opacity(0.75))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FloatingPaper: ViewModifier {
    var radius: CGFloat
    func body(content: Content) -> some View {
        content
            .background(Color.paper.opacity(0.97), in: RoundedRectangle(cornerRadius: radius))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color(hex: "B89C72").opacity(0.8), lineWidth: 1.5))
            .shadow(color: Color(hex: "57442F").opacity(0.22), radius: 7, x: 0, y: 4)
    }
}
extension View {
    func floatingPaper(radius: CGFloat) -> some View { modifier(FloatingPaper(radius: radius)) }
}
