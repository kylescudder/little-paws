import SwiftUI

extension Color {
    init(hex: String) {
        let value = UInt64(hex, radix: 16) ?? 0
        self.init(.sRGB, red: Double((value >> 16) & 255) / 255, green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255, opacity: 1)
    }
    static let ink = Color(hex: "513525")
    static let paper = Color(hex: "FFF0D2")
    static let moss = Color(hex: "77633F")
    static let clay = Color(hex: "BC7250")
}
struct CozyButtonStyle: ButtonStyle {
    static let minimumSize: CGFloat = 44
    var accent = false
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10)
        return configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .padding(.horizontal, 10)
            .frame(minWidth: Self.minimumSize, minHeight: Self.minimumSize)
            .contentShape(Rectangle())
            .foregroundStyle(accent ? Color.paper : Color.ink)
            .background(accent ? Color.moss : Color(hex: "EFD9AD"), in: shape)
            .overlay(shape.strokeBorder(Color.ink.opacity(0.22), lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
struct PaperBox<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(12).background(Color.paper)
            .overlay(Rectangle().strokeBorder(Color(hex: "CCA36E"), lineWidth: 2))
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
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color(hex: "BA8B56").opacity(0.8), lineWidth: 1.5))
            .shadow(color: Color(hex: "573424").opacity(0.22), radius: 7, x: 0, y: 4)
    }
}
extension View {
    func floatingPaper(radius: CGFloat) -> some View { modifier(FloatingPaper(radius: radius)) }
}

/// Keeps the panel's navigation and close button reachable while its contents scroll.
struct PanelFrame<Title: View, Content: View>: View {
    let close: () -> Void
    @ViewBuilder var title: Title
    @ViewBuilder var content: (ScrollViewProxy) -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                title
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .bold))
                }.buttonStyle(CozyButtonStyle()).accessibilityLabel("Close panel")
            }.padding(4)
            Rectangle().fill(Color(hex: "D3BD94")).frame(height: 1)
            ScrollViewReader { proxy in
                ScrollView {
                    content(proxy)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .id("panelTop")
                }
            }
        }
    }
}
