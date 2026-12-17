import SwiftUI

/// A picture of the player's own café, drawn by the same painter as the room. Inside photos use the
/// camera the player framed; outside photos show the street front.
struct CafePhoto: View {
    let store: GameStore
    let camera: CafeCamera
    let outside: Bool
    let caption: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            if outside {
                StreetView(game: store.game, season: store.season, weather: store.weather, guestsWelcome: store.location.operating)
            } else {
                Canvas { context, size in
                    let layout = CafeLayout(store.game)
                    let service = ServicePlan(store.game, layout: layout, operating: store.location.operating, weather: store.weather.kind,
                                              neighbours: store.location.neighbourReservations)
                    let b = layout.bounds
                    let (fill, raise) = CafeScene.framing(layout: layout, service: service, size: size)
                    let scale = fill * camera.zoom
                    var ctx = context
                    ctx.translateBy(x: (size.width - b.width * scale) / 2 + camera.offset.width,
                                    y: (size.height - b.height * scale) / 2 - raise + camera.offset.height)
                    ctx.scaleBy(x: scale, y: scale)
                    ctx.translateBy(x: -b.minX, y: -b.minY)
                    CafeScene(store: store, camera: .constant(camera), onRoomTap: { _ in })
                        .drawPhoto(PixelPainter(context: ctx), layout: layout, service: service)
                }
                .background(Color(hex: "C2CCA5"))
            }
            if let caption {
                Text(caption)
                    .font(.system(size: 15, weight: .bold, design: .serif)).foregroundStyle(Color.ink)
                    .lineLimit(2).multilineTextAlignment(.center)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(Color.paper.opacity(0.94), in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(hex: "BA8B56"), lineWidth: 1.5))
                    .padding(.bottom, 16)
            }
        }
        .clipped()
    }

    /// The zoom that shows the whole café, with a little garden around it.
    @MainActor static func wholeCafe(store: GameStore, size: CGSize) -> CafeCamera {
        let layout = CafeLayout(store.game)
        let service = ServicePlan(store.game, layout: layout, operating: store.location.operating, weather: store.weather.kind,
                                  neighbours: store.location.neighbourReservations)
        let b = layout.bounds
        let (fill, raise) = CafeScene.framing(layout: layout, service: service, size: size)
        let zoom = min(size.width / b.width, size.height / b.height) / fill * 0.94
        // Undo the live view's lift towards the doorstep, so the whole room sits in the middle.
        return CafeCamera(offset: CGSize(width: 0, height: raise), zoom: zoom)
    }
}

/// Photo mode hides every plaque, dock and panel. Tapping the scene brings the controls back.
struct PhotoModeControls: View {
    @Bindable var store: GameStore
    let camera: CafeCamera
    let screen: CGSize
    @Binding var outside: Bool
    @Binding var showControls: Bool
    let exit: () -> Void
    @State private var caption = true
    @State private var flash = false
    @State private var showingAlbum = false
    @State private var note: String?

    var body: some View {
        ZStack {
            if outside {
                StreetView(game: store.game, season: store.season, weather: store.weather, guestsWelcome: store.location.operating)
                    .ignoresSafeArea()
                    .onTapGesture { showControls.toggle() }
            }
            if showControls && !showingAlbum {
                VStack {
                    if let note {
                        Text(note).font(.system(size: 12, weight: .bold, design: .rounded))
                            .padding(.horizontal, 14).padding(.vertical, 9).floatingPaper(radius: 12)
                            .accessibilityIdentifier("photoNote")
                    }
                    Spacer()
                    toolbar
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
            }
            if flash { Color.white.opacity(0.85).ignoresSafeArea().allowsHitTesting(false) }
            if showingAlbum {
                AlbumView(store: store) { showingAlbum = false }
                    .frame(maxWidth: 760).padding(14)
            }
        }
        .foregroundStyle(Color.ink)
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            Button(action: exit) { Label("Done", systemImage: "xmark") }
                .buttonStyle(CozyButtonStyle()).accessibilityIdentifier("leavePhotoMode")
            Picker("View", selection: $outside) {
                Text("Inside").tag(false)
                Text("Outside").tag(true)
            }.pickerStyle(.segmented).frame(width: 150).accessibilityIdentifier("photoView")
            Toggle(isOn: $caption) { Label("Caption", systemImage: "text.below.photo") }
                .toggleStyle(.button).tint(Color.moss).font(.system(size: 12, weight: .bold, design: .rounded))
                .accessibilityIdentifier("photoCaption")
            Button(action: shoot) {
                Image(systemName: "camera.fill").font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.paper).frame(width: 52, height: 52)
                    .background(Color.moss, in: Circle())
                    .overlay(Circle().strokeBorder(Color.paper, lineWidth: 3))
            }
            .buttonStyle(.plain).accessibilityLabel("Take photo").accessibilityIdentifier("takePhoto")
            Button { showingAlbum = true } label: { Label("Album · \(store.photoCount)", systemImage: "photo.on.rectangle") }
                .buttonStyle(CozyButtonStyle()).accessibilityIdentifier("openAlbum")
            Button { showControls = false } label: { Image(systemName: "eye.slash") }
                .buttonStyle(CozyButtonStyle()).accessibilityLabel("Hide controls")
        }
        .lineLimit(1).padding(7).floatingPaper(radius: 14)
    }

    private func shoot() {
        guard store.takePhoto(outside: outside, camera: camera, size: screen, caption: caption) else { return }
        withAnimation(.easeOut(duration: 0.08)) { flash = true }
        withAnimation(.easeIn(duration: 0.35).delay(0.1)) { flash = false }
        note = "Saved to your album"
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            note = nil
        }
    }
}

/// This save's photos and day memories, newest first. Pictures stay on this device.
struct AlbumView: View {
    let store: GameStore
    let close: () -> Void
    @State private var selected: String?
    @State private var deleting: CafeMemory?
    private var memories: [CafeMemory] { store.creative.album.reversed() }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Photo album").font(.system(size: 21, weight: .bold, design: .serif))
                Text("\(memories.count) \(memories.count == 1 ? "picture" : "pictures")")
                    .font(.system(size: 11, design: .rounded)).foregroundStyle(Color.moss)
                    .accessibilityIdentifier("albumCount")
                Spacer()
                Button(selected == nil ? "Close album" : "All photos") { if selected == nil { close() } else { selected = nil } }
                    .buttonStyle(CozyButtonStyle())
            }
            if let selected, let index = memories.firstIndex(where: { $0.id == selected }) {
                enlarged(memories[index], index: index)
            } else if memories.isEmpty {
                Text("Take a photo, or finish a café day: a picture of each day is kept here automatically.")
                    .font(.system(size: 13, design: .rounded)).frame(maxWidth: .infinity, minHeight: 120)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                        ForEach(memories) { memory in
                            Button { selected = memory.id } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Color.clear.frame(height: 84).frame(maxWidth: .infinity)
                                        .overlay { AlbumPicture(album: store.album, id: memory.id) }.clipped()
                                    Text(memory.kind == .day ? "Day \(memory.day) memory" : "Photo · Day \(memory.day)")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(memory.caption)
                            .accessibilityIdentifier("albumPhoto")
                        }
                    }
                }
            }
        }
        .padding(14).floatingPaper(radius: 16)
        .alert("Delete this picture?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { memory in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                selected = nil
                store.deleteMemory(memory.id)
            }
        } message: { memory in Text(memory.caption) }
    }

    private func enlarged(_ memory: CafeMemory, index: Int) -> some View {
        VStack(spacing: 8) {
            AlbumPicture(album: store.album, id: memory.id).aspectRatio(contentMode: .fit)
                .frame(maxHeight: .infinity)
                .accessibilityLabel(memory.caption).accessibilityIdentifier("albumEnlarged")
            Text(memory.caption).font(.system(size: 12, weight: .semibold, design: .rounded)).lineLimit(2)
            HStack {
                Button { selected = memories[max(0, index - 1)].id } label: { Image(systemName: "chevron.left") }
                    .disabled(index == 0).accessibilityLabel("Newer picture")
                Spacer()
                Text(memory.taken.formatted(date: .abbreviated, time: .shortened)).font(.system(size: 10, design: .rounded))
                Spacer()
                Button("Delete", role: .destructive) { deleting = memory }
                Button { selected = memories[min(memories.count - 1, index + 1)].id } label: { Image(systemName: "chevron.right") }
                    .disabled(index == memories.count - 1).accessibilityLabel("Older picture")
            }.buttonStyle(CozyButtonStyle())
        }
    }
}

/// Loads one picture from disk, with a paper placeholder if it has gone missing.
struct AlbumPicture: View {
    let album: PhotoAlbum
    let id: String
    @State private var image: UIImage?
    @State private var missing = false

    var body: some View {
        Group {
            if let image { Image(uiImage: image).resizable().interpolation(.medium).aspectRatio(contentMode: .fill) }
            else {
                Color(hex: "EEE3C8").overlay {
                    Image(systemName: missing ? "photo.badge.exclamationmark" : "photo").foregroundStyle(Color.moss)
                }
            }
        }
        .task(id: id) {
            image = album.image(id)
            missing = image == nil
        }
    }
}
