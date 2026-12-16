import Foundation

/// The three independent mix controls.
enum SoundBus: String, CaseIterable, Sendable {
    case music, ambience, effects
}

/// Every bundled clip. Rendered offline by Scripts/RenderSound.swift; nothing is sampled.
enum SoundClip: String, CaseIterable, Sendable {
    case score, morning, evening, breeze, rain, fire, chatter
    case bell, steam, cups, cutlery, purr, meow

    var bus: SoundBus {
        switch self {
        case .score: .music
        case .morning, .evening, .breeze, .rain, .fire, .chatter: .ambience
        case .bell, .steam, .cups, .cutlery, .purr, .meow: .effects
        }
    }
    /// Names shown in "In the room now" and read by VoiceOver.
    var title: String {
        switch self {
        case .score: "Window Seat on piano and guitar"
        case .morning: "Morning birds"
        case .evening: "Evening crickets"
        case .breeze: "Wind at the windows"
        case .rain: "Rain on the windows"
        case .fire: "A crackling fire"
        case .chatter: "Quiet chatter"
        case .bell: "Door bell"
        case .steam: "Steam wand"
        case .cups: "Clinking cups"
        case .cutlery: "Cutlery"
        case .purr: "A purr"
        case .meow: "A meow"
        }
    }
}

/// Furniture that makes a sound of its own. A new piece only needs its id listed here.
/// A placed hearth crackles whenever the room is heard; the piano and record player
/// bring the tune forward once their guest arrives (FurnitureActivity), and every
/// activity guest rings the door bell on the way in.
enum SoundFurniture {
    static let hearths: Set<String> = ["fireplace"]
    static let musicHosts: Set<FurnitureActivity.Kind> = [.piano, .records]
}

/// A read-only projection of the room being visited. Audio never advances the simulation.
struct SoundScene: Equatable, Sendable {
    enum Place: Equatable, Sendable { case menu, cafe(String) }
    let place: Place
    let phase: DayPhase
    let tick: Int
    let weather: WeatherKind
    let serving: Bool
    /// Guests served in the last few café minutes. Drives how lively the chatter is.
    let guests: Int
    let paused: Bool
    let hearth: Bool
    /// A visiting pianist or a listener at the record player is in the room.
    let liveMusic: Bool
    /// Service ticks at which activity guests come through the door.
    let arrivals: [Double]

    init(location: CafeLocation, weather: WeatherKind, paused: Bool) {
        let game = location.state
        place = .cafe(location.id)
        phase = game.phase
        tick = game.tick
        self.weather = weather
        serving = location.operating && game.phase == .service
        guests = (game.serviceBatches ?? []).filter { game.tick - $0.tick < 12 }.reduce(0) { $0 + $1.served }
        self.paused = paused && game.phase == .service
        hearth = game.furniture.contains { SoundFurniture.hearths.contains($0.furnitureID) }
        // Only rooms with an activity piece pay for the arrangement query.
        let hosts = Set(FurnitureActivity.Kind.allCases.map(\.pieceID))
        let groups = game.phase == .preparation || !game.furniture.contains { hosts.contains($0.furnitureID) }
            ? [] : game.activities(weather: weather).filter { $0.isActive(in: game, operating: location.operating) || $0.kind.arrival > game.tick }
        liveMusic = groups.contains { SoundFurniture.musicHosts.contains($0.kind) && $0.isActive(in: game, operating: location.operating) }
        arrivals = location.operating ? groups.filter { $0.sleeper == nil }.flatMap { group in
            group.places.indices.map { Double(group.kind.arrival) + Double($0) * 0.6 + 0.15 }
        } : []
    }

    /// The title screen: the tune and the weather outside, softly.
    init(menuWeather weather: WeatherKind) {
        place = .menu
        phase = .preparation
        tick = 0
        self.weather = weather
        serving = false
        guests = 0
        paused = false
        hearth = false
        liveMusic = false
        arrivals = []
    }

    var late: Bool { phase == .review || (phase == .service && tick >= 210) }
    private var cafe: String? { if case .cafe(let id) = place { id } else { nil } }

    /// Looping layers and their gain before the player's mix, 0...1.
    var beds: [SoundClip: Float] {
        var mix: [SoundClip: Float] = [:]
        let outside: Float = place == .menu ? 0.45 : 1
        switch weather {
        case .rain:
            mix[.rain] = 0.85 * outside
        case .snow:
            mix[.breeze] = 0.38 * outside
        case .windy:
            mix[.breeze] = 0.75 * outside
            mix[late ? .evening : .morning] = 0.45 * outside
        case .cloudy:
            mix[late ? .evening : .morning] = 0.55 * outside
        case .clear:
            mix[late ? .evening : .morning] = (cafe == "garden" ? 1 : 0.74) * outside
        }
        if cafe != nil {
            // A lit hearth piece is always heard. Otherwise the kitchen stove is lit on cold, wet evenings.
            if hearth { mix[.fire] = 0.75 }
            else if weather == .snow || (late && weather == .rain) { mix[.fire] = 0.45 }
        }
        mix[.score] = liveMusic ? 1 : phase == .review ? 0.7 : place == .menu ? 0.8 : 0.82
        if serving && guests > 0 && !paused {
            mix[.chatter] = min(0.75, 0.3 + 0.08 * Float(guests)) * (cafe == "bookshop" ? 0.6 : 1)
        }
        if paused {
            // Service stands still: no voices, the tune and the weather carry on quietly.
            for clip in mix.keys where clip != .score { mix[clip]! *= 0.4 }
            mix[.score]! *= 0.6
        }
        return mix
    }
}

/// Combines a scene with the player's levels and the device's audio situation.
enum SoundMix {
    /// Sliders are linear for the player; loudness is closer to the square.
    static func gain(_ level: Float) -> Float { level * level }

    static func targets(_ scene: SoundScene?, levels: SoundLevels, otherAudio: Bool, voiceOver: Bool) -> [SoundClip: Float] {
        guard let scene else { return [:] }
        var targets: [SoundClip: Float] = [:]
        for (clip, value) in scene.beds {
            var level = value * gain(levels[clip.bus])
            // Another app's music or podcast takes the place of ours; the room stays.
            if clip.bus == .music && otherAudio { level = 0 }
            // Keep speech clear: VoiceOver lowers the tune and the voices.
            if voiceOver && (clip == .score || clip == .chatter) { level *= 0.5 }
            if level > 0.001 { targets[clip] = level }
        }
        return targets
    }

    /// Base loudness of each effect before the player's level and random variation.
    static func effect(_ clip: SoundClip) -> Float {
        switch clip {
        case .bell: 0.7
        case .steam: 0.5
        case .cups: 0.6
        case .cutlery: 0.5
        case .purr: 0.85
        case .meow: 0.5
        default: 0
        }
    }
    /// Minimum real seconds between two plays of the same effect, at any speed.
    static func spacing(_ clip: SoundClip) -> Double {
        switch clip {
        case .bell: 4
        case .steam: 7
        case .cups: 3
        case .cutlery: 4
        case .purr: 30
        case .meow: 55
        default: 0
        }
    }
    /// Effects allowed to overlap, so a busy moment never turns into a burst.
    static let maximumVoices = 3
}
