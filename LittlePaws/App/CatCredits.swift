import SwiftUI

struct CatCredits: View {
    let backToMenu: () -> Void
    @State private var selection: Int?
    private let cats = CatStaff.candidates

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Label("Credits", systemImage: "pawprint.fill")
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    Button(action: back) {
                        Label(selection == nil ? "Back to menu" : "Back to credits", systemImage: "chevron.left")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .frame(height: 44).contentShape(Rectangle())
                    }
                    Spacer()
                }
            }
            if let selection {
                enlargedPhoto(at: selection)
            } else {
                album
            }
        }
        .padding(.horizontal, 16).padding(.bottom, 16).padding(.top, 4)
        .foregroundStyle(Color.ink)
        .buttonStyle(.plain)
        .floatingPaper(radius: 18)
        .accessibilityAction(.escape, back)
    }

    private func back() {
        if selection != nil { selection = nil } else { backToMenu() }
    }

    private var album: some View {
        GeometryReader { geometry in
            let gap: CGFloat = 10
            let width = (geometry.size.width - 3 * gap) / 4
            let height = (geometry.size.height - gap) / 2
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: gap), count: 4), spacing: gap) {
                ForEach(cats.indices, id: \.self) { index in
                    let cat = cats[index]
                    Button { selection = index } label: {
                        VStack(spacing: 2) {
                            photo(cat)
                                .scaledToFill()
                                .frame(width: width - 10, height: height - 38,
                                       alignment: cat.id == "duffy" ? .top : .center)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                .accessibilityHidden(true)
                            caption(cat)
                        }
                        .padding(5)
                        .contentShape(Rectangle())
                        .background(Color(hex: "FFFBEE"), in: RoundedRectangle(cornerRadius: 9))
                        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color(hex: "DAB785")))
                        .shadow(color: Color.ink.opacity(0.13), radius: 1, y: 2)
                    }
                    .accessibilityLabel("Photo of \(cat.name)")
                    .accessibilityHint("Enlarge photo")
                }
            }
        }
    }

    private func enlargedPhoto(at index: Int) -> some View {
        let cat = cats[index]
        return HStack(spacing: 12) {
            Button { selection = (index + cats.count - 1) % cats.count } label: {
                Image(systemName: "chevron.left.circle.fill").frame(width: 48, height: 48)
            }.accessibilityLabel("Previous cat")
            VStack(spacing: 6) {
                photo(cat).scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityLabel("Photo of \(cat.name)")
                caption(cat)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
            Button { selection = (index + 1) % cats.count } label: {
                Image(systemName: "chevron.right.circle.fill").frame(width: 48, height: 48)
            }.accessibilityLabel("Next cat")
        }.font(.system(size: 32)).foregroundStyle(Color.moss)
    }

    private func photo(_ cat: CatStaff) -> Image {
        Image("cat-\(cat.id)").resizable()
    }

    private func caption(_ cat: CatStaff) -> some View {
        HStack(spacing: 4) {
            CatPortrait(cat: cat).frame(width: 26, height: 26).accessibilityHidden(true)
            Text(cat.name).font(.system(size: 16, weight: .bold, design: .rounded))
        }.foregroundStyle(Color.ink)
    }
}
