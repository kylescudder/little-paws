import SwiftUI

/// Feeds the director from the store a few times a second. It only reads the game:
/// sound follows the room, the weather, pause and speed, and never moves the clock.
private struct Soundscape: ViewModifier {
    let store: GameStore
    let sound: SoundDirector
    let inCafe: Bool
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .task(id: inCafe) {
                while !Task.isCancelled {
                    feed()
                    try? await Task.sleep(for: .milliseconds(250))
                }
            }
            .onChange(of: scenePhase) { _, phase in
                // Backgrounding, the app switcher and a locked screen all go quiet at once.
                if phase == .active { sound.resume() } else { sound.suspend() }
            }
            .onChange(of: sound.settings.levels) { _, _ in sound.mix() }
    }

    private func feed() {
        guard scenePhase == .active else { return }
        guard inCafe else {
            sound.update(scene: SoundScene(menuWeather: store.weather.kind))
            return
        }
        let scene = SoundScene(location: store.location, weather: store.weather.kind, paused: store.paused)
        sound.update(scene: scene, day: store.game.day, batches: store.game.serviceBatches ?? [],
                     serviceTime: store.serviceTime(at: Date()))
    }
}

extension View {
    func soundscape(store: GameStore, sound: SoundDirector, inCafe: Bool) -> some View {
        modifier(Soundscape(store: store, sound: sound, inCafe: inCafe))
    }
}

/// The three mix controls, shown in Your café.
struct SoundSettingsSection: View {
    @Environment(SoundDirector.self) private var sound

    var body: some View {
        @Bindable var settings = sound.settings
        VStack(alignment: .leading, spacing: 10) {
            Text("Sound").font(.system(size: 17, weight: .bold, design: .serif))
            level("Music", detail: "Piano and guitar", icon: "music.note", value: $settings.levels.music, id: "musicVolume")
            level("Café ambience", detail: "Weather, birds, fire and chatter", icon: "cloud.rain", value: $settings.levels.ambience, id: "ambienceVolume")
            level("Sound effects", detail: "Door bell, cups, steam and cats", icon: "bell", value: $settings.levels.effects, id: "effectsVolume")
            let heard = sound.audible.map(\.title)
            Text(heard.isEmpty ? "The room is quiet." : "In the room now: \(heard.joined(separator: ", ")).")
                .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.moss)
                .accessibilityIdentifier("soundNowPlaying")
                .accessibilityValue(effectsHeard)
            Text("Sound follows the silent switch. The music rests while another app is playing, and everything stops when you leave.")
                .font(.system(size: 10, design: .rounded)).foregroundStyle(Color.ink.opacity(0.75)).lineSpacing(2)
        }
    }

    private var effectsHeard: String {
        #if DEBUG
        "\(sound.effectsPlayed) effects"
        #else
        ""
        #endif
    }

    private func level(_ title: String, detail: String, icon: String, value: Binding<Float>, id: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Label(title, systemImage: icon).font(.system(size: 11, weight: .bold, design: .rounded))
                Spacer()
                Text(value.wrappedValue == 0 ? "Off" : "\(Int((value.wrappedValue * 100).rounded()))%")
                    .font(.system(size: 10, design: .rounded).monospacedDigit()).foregroundStyle(Color.moss)
            }
            Slider(value: value, in: 0...1, step: 0.05)
                .tint(Color.moss)
                .accessibilityLabel(title)
                .accessibilityHint(detail)
                .accessibilityIdentifier(id)
        }
    }
}
