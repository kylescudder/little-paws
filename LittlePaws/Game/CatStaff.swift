import Foundation

struct CatStaff: Identifiable, Codable, Sendable {
    var id: String
    var name: String
    var personality: String
    var color: String
    var favorite: String
    var role: String
    var skill: Int = 1
    var morale: Int = 90
    var energy: Int = 100
    var payBand: Int = 0
    var resting: Bool = false
    var accessory: String = "Bandana"
    var lessons: [String: Int]?
    var memories: [CatMemory]?
    var wage: Int { 12 + payBand * 5 + skill * 2 }
    // This order is also the welcome order across every café.
    static let candidates: [CatStaff] = [
        .init(id: "ollie", name: "Ollie", personality: "Gentle • saves you the sunny seat", color: "303033", favorite: "Barista", role: "Barista"),
        .init(id: "freddie", name: "Freddie", personality: "Dreamy • naps beside the mixing bowl", color: "F5EEE0", favorite: "Baker", role: "Baker"),
        .init(id: "eddie", name: "Eddie", personality: "Sunny • welcomes every neighbour", color: "DAA56A", favorite: "Host", role: "Host"),
        .init(id: "echo", name: "Echo", personality: "Thoughtful • remembers your usual", color: "22272B", favorite: "Barista", role: "Barista"),
        .init(id: "snips", name: "Snips", personality: "Curious • checks every biscuit tin", color: "292729", favorite: "Baker", role: "Baker"),
        .init(id: "duffy", name: "Duffy", personality: "Sweet • always ready for a snack", color: "9A805A", favorite: "Host", role: "Host"),
        .init(id: "charlie", name: "Charlie", personality: "Cosy • finds the softest blanket", color: "EEE8DA", favorite: "Baker", role: "Baker"),
        .init(id: "sal", name: "Sal", personality: "Patient • keeps everyone company", color: "8F8575", favorite: "Host", role: "Host")
    ]
    var unlockGoodwill: Int {
        guard let index = Self.candidates.firstIndex(where: { $0.id == id }) else { return 0 }
        return [0, 0, 12, 24, 40, 55, 70, 90][index]
    }
    func recruitmentMessage(welcomedIDs: Set<String>, goodwill: Int) -> String? {
        guard let index = Self.candidates.firstIndex(where: { $0.id == id }) else { return "This friend isn't in the welcome book." }
        if let earlier = Self.candidates.prefix(index).first(where: { !welcomedIDs.contains($0.id) }) {
            return "Welcome \(earlier.name) first · \(unlockGoodwill) goodwill for \(name)."
        }
        guard goodwill >= unlockGoodwill else { return "Meet \(name) at \(unlockGoodwill) neighbourhood goodwill (\(goodwill)/\(unlockGoodwill))." }
        return nil
    }
    var appearance: CatAppearance? { CatAppearance.forCat(id) }
}
