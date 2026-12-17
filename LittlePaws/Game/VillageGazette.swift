import Foundation

/// The morning paper. Every story is read from saved progress, so reading it changes nothing
/// and the same morning always prints the same edition.
struct VillageGazette: Sendable {
    struct Column: Identifiable, Sendable {
        let id: String
        let title: String
        let body: String
    }
    let edition: Int
    let headline: String
    let standfirst: String
    let columns: [Column]
}

extension Neighborhood {
    func gazette(season: CafeSeason?) -> VillageGazette {
        let day = villageDay
        let records = villageRecords
        let fresh = VillagePlace.allCases
            .compactMap { place in records.restored[place.id].map { (place, $0) } }
            .filter { day - $0.1 <= 2 }
            .max { $0.1 < $1.1 }
        let waiting = VillagePlace.allCases.first(where: visitorWaiting)
        let newestStamp = Achievement.all
            .compactMap { a in records.stamps[a.id].map { (a, $0) } }
            .filter { day - $0.1 <= 1 }
            .max { $0.1 < $1.1 }
        let yesterday = locations.compactMap { $0.state.history.last }.filter { $0.day == day - 1 }
        let served = yesterday.reduce(0) { $0 + $1.served }

        let headline: String
        let standfirst: String
        if let (place, _) = fresh {
            headline = place.story.headline
            standfirst = "\(place.name) reopens thanks to " + (sponsorName(for: place) ?? "a local café") + ". " + place.story.restoredNote
        } else if let waiting {
            headline = "\(waiting.story.visitor) spotted near \(waiting.name)"
            standfirst = waiting.story.visitorHint + " Readers are asked to say hello."
        } else if let (stamp, _) = newestStamp {
            headline = "A new stamp: \(stamp.title)"
            standfirst = "Our correspondent confirms another page of the achievement book is filling up."
        } else if served > 0 {
            headline = "\(served) happy visits yesterday"
            standfirst = locations.count == 1
                ? "\(locations[0].state.cafeName) kept the kettle on all day."
                : "Across \(locations.count) cafés, one shared purse and a great many saucers."
        } else {
            headline = "A quiet morning on Paw Lane"
            standfirst = "The kettle is on. The street is waiting to see what you do next."
        }

        var columns: [VillageGazette.Column] = []
        if !yesterday.isEmpty {
            let lines = locations.compactMap { cafe -> String? in
                guard let report = cafe.state.history.last, report.day == day - 1 else { return nil }
                return "\(cafe.state.cafeName): \(report.served) visits, \(report.profit >= 0 ? "+" : "")\(report.profit) coins."
            }
            columns.append(.init(id: "cafes", title: "Around the cafés", body: lines.joined(separator: "\n")))
        }
        if let next = nextProject {
            let body: String
            if goodwill < next.goodwill {
                body = "Neighbours hope to fix up \(next.name) once goodwill reaches \(next.goodwill). It stands at \(goodwill)."
            } else {
                body = "\(next.name) needs \(next.cost) coins. \(next.story.request)"
            }
            columns.append(.init(id: "fund", title: "Community fund", body: body))
        } else {
            columns.append(.init(id: "fund", title: "Community fund", body: "Every project is complete. The committee has taken up knitting."))
        }
        if let weather {
            let days = weather.daysRemaining
            columns.append(.init(id: "weather", title: "Weather", body: "\(weather.kind.label) for \(days) more café \(days == 1 ? "day" : "days")."))
        }
        let upcoming = invitations(season: season)
            .compactMap { invite in invite.nextDay.map { (invite, $0) } }
            .filter { $0.1 >= day }
            .min { $0.1 < $1.1 }
        if let (invite, when) = upcoming {
            columns.append(.init(id: "notices", title: "Notices", body: "\(invite.title) · " + (when == day ? "today" : "day \(when)") + ". All welcome."))
        }
        let letters = mail.count
        columns.append(.init(id: "post", title: "Letters & stamps",
                             body: "\(stampCount) of \(Achievement.all.count) stamps collected · \(letters) \(letters == 1 ? "letter" : "letters") in the post."))
        return .init(edition: day, headline: headline, standfirst: standfirst, columns: columns)
    }

    func sponsorName(for place: VillagePlace) -> String? {
        guard let id = village?.sponsors[place.id] else { return nil }
        return locations.first { $0.id == id }?.state.cafeName
    }
}
