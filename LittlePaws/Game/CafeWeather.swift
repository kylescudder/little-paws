import Foundation

enum CafeSeason: String, CaseIterable, Sendable {
    case spring = "Spring", summer = "Summer", autumn = "Autumn", winter = "Winter"
    init(date: Date, calendar: Calendar = .current) {
        switch calendar.component(.month, from: date) {
        case 3...5: self = .spring
        case 6...8: self = .summer
        case 9...11: self = .autumn
        default: self = .winter
        }
    }
}

enum WeatherKind: String, CaseIterable, Codable, Sendable {
    case clear, cloudy, rain, snow, windy
    var label: String {
        switch self { case .clear: "Clear"; case .cloudy: "Cloudy"; case .rain: "Rain"; case .snow: "Snow"; case .windy: "Breezy" }
    }
    var symbol: String {
        switch self { case .clear: "sun.max"; case .cloudy: "cloud"; case .rain: "cloud.rain"; case .snow: "cloud.snow"; case .windy: "wind" }
    }
}

/// One neighbourhood forecast, measured in café days. Real time never consumes it.
struct CafeWeather: Codable, Equatable, Sendable {
    private(set) var kind: WeatherKind = .clear
    private(set) var daysRemaining = 1
    private(set) var seed: UInt64

    init(seed: UInt64, season: CafeSeason) {
        self.seed = seed
        roll(season: season)
    }
    init(kind: WeatherKind, daysRemaining: Int, seed: UInt64 = 17) {
        self.kind = kind
        self.daysRemaining = max(1, daysRemaining)
        self.seed = seed
    }
    mutating func advance(season: CafeSeason) {
        if daysRemaining > 1 { daysRemaining -= 1 }
        else { roll(season: season) }
    }
    mutating func adapt(to season: CafeSeason) {
        // A calendar jump must not leave a winter snow forecast falling in summer.
        if kind == .snow && season != .winter { kind = .rain }
    }
    private mutating func random(_ upperBound: UInt64) -> Int {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Int((seed >> 32) % upperBound)
    }
    private mutating func roll(season: CafeSeason) {
        let choices: [WeatherKind]
        switch season {
        case .spring: choices = [.clear,.cloudy,.rain,.rain,.windy]
        case .summer: choices = [.clear,.clear,.clear,.cloudy,.rain,.windy]
        case .autumn: choices = [.clear,.cloudy,.rain,.rain,.windy,.windy]
        case .winter: choices = [.clear,.cloudy,.rain,.snow,.snow,.windy]
        }
        kind = choices[random(UInt64(choices.count))]
        daysRemaining = 1 + random(3)
    }
    /// Gentle periodic gusts can accompany every forecast; breezy days have longer gusts.
    func gust(at time: TimeInterval) -> Double {
        let phase = (max(0,time) + Double(seed % 37)).truncatingRemainder(dividingBy: 48)
        let length = kind == .windy ? 24.0 : 10.0
        guard phase < length else { return 0 }
        return sin(phase / length * .pi) * (kind == .windy ? 1 : 0.45)
    }
}
