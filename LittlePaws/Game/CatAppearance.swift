/// Photo-inspired coats shared by portraits and the cats walking around the room.
/// Identity selects the art, so older saves need no new required Codable fields.
enum CatAppearance: String, Sendable {
    case ollie, freddie, eddie, echo, snips, duffy, charlie, sal

    static func forCat(_ id: String) -> Self? { Self(rawValue: id) }
    var shadow: String {
        switch self {
        case .ollie: "1D2024"
        case .freddie: "C7BFB3"
        case .eddie: "9B6D43"
        case .echo: "151C20"
        case .snips: "1F2023"
        case .duffy: "51473C"
        case .charlie: "B9B2A8"
        case .sal: "494A42"
        }
    }
    var highlight: String {
        switch self {
        case .ollie: "47474D"
        case .freddie: "FFF9EF"
        case .eddie: "F0C78B"
        case .echo: "3B4145"
        case .snips: "A5764D"
        case .duffy: "C0A56E"
        case .charlie: "FFF8EB"
        case .sal: "B0A593"
        }
    }
    var eyes: String {
        switch self {
        case .ollie: "C5D083"
        case .freddie: "7C786E"
        case .eddie: "B7AB6A"
        case .echo: "B7BF7E"
        case .snips: "A7A36B"
        case .duffy: "ADBD8C"
        case .charlie: "B0B682"
        case .sal: "B5B875"
        }
    }
    var nose: String { self == .ollie ? "857480" : self == .snips || self == .duffy || self == .sal ? "AA7E6A" : "D59A9E" }
    var fluffy: Bool { self == .freddie || self == .charlie }
    var description: String {
        switch self {
        case .ollie: "a charcoal black cat with green gold eyes"
        case .freddie: "a fluffy white cat with sleepy eyes and a pink nose"
        case .eddie: "a ginger tabby with cream paws and muzzle"
        case .echo: "a black and white tuxedo cat with a white nose blaze"
        case .snips: "a dark tortoiseshell cat with a golden face patch"
        case .duffy: "a golden brown tabby with a pale chin"
        case .charlie: "a fluffy black and white cat with a pink nose"
        case .sal: "a brown tabby with a broad white bib and paws"
        }
    }
}
