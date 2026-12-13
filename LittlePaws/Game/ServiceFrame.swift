import Foundation

/// Presentation only. Neither drawing nor sampling a stage makes a sale or pays a tip.
struct ServiceFrame {
    enum Stage: String {
        case entering, ordering, collecting, eating, chatting, happy, tipping, leaving, unavailable
    }
    enum Job: String {
        case idle, brewing, baking, carrying, serving, returning, stretching, yawning, grooming
    }
    struct Guest {
        let visit: ServicePlan.Visit
        let point: CGPoint
        let stage: Stage
    }
    struct Worker {
        let cat: CatStaff
        let point: CGPoint
        let job: Job
        let order: ServicePlan.Visit?
    }
    let guests: [Guest]
    let staff: [Worker]
    let beat: Int
    let activityWalks: [String: CGPoint]

    func description(menu: [MenuItem]) -> String {
        let orders = guests.filter { !$0.visit.companion }.map { guest in
            let visit = guest.visit
            let name = menu.first { $0.id == visit.batch.recipeID }?.name ?? "No menu"
            return "\(visit.paired ? "Pair" : "Guest")\(visit.takeaway ? " to go" : "") \(guest.stage.rawValue) · \(name)"
        }
        let jobs = staff.filter { $0.job != .idle }.map { "\($0.cat.name) \($0.job.rawValue)" }
        return (orders + jobs).joined(separator: ", ")
    }
}

extension ServicePlan {
    /// The same sample drives painting, accessibility and hit testing. Reduce Motion
    /// keeps positions fixed while still showing changes to an order.
    func frame(at time: Double, reduced: Bool) -> ServiceFrame {
        let guests = visits.compactMap { visit -> ServiceFrame.Guest? in
            let age = time - Double(visit.batch.tick)
            let delay = reduced ? 0 : Double(visit.index) * 0.34
            // A takeaway guest heads out soon after collecting their order at 5.25.
            let departure = visit.takeaway ? 6.75 : visit.fulfilled ? 10.25 : 4.75
            if reduced && visits.contains(where: {
                $0.batch.tick > visit.batch.tick && Double($0.batch.tick) <= time && $0.seat == visit.seat
            }) { return nil }
            guard age >= delay, age < departure + (reduced ? 0 : 2.65 + delay) else { return nil }
            let stage: ServiceFrame.Stage
            var point = visit.seat
            if age >= departure {
                stage = .leaving
                point = position(on: visit.path, fraction: 1 - (age - departure - delay) / 2.65)
            } else if !reduced && age < 2.65 + delay {
                stage = .entering
                point = position(on: visit.path, fraction: (age - delay) / 2.65)
            } else if !visit.fulfilled {
                stage = .unavailable
            } else if age < 5.25 {
                stage = .ordering
            } else if visit.takeaway {
                stage = .collecting
            } else if age < 7.5 || (!visit.paired && age < 8.5) {
                stage = .eating
            } else if age < 8.5 {
                stage = .chatting
            } else if age < 9.4 {
                stage = .happy
            } else {
                stage = .tipping
            }
            return .init(visit: visit, point: point, stage: stage)
        }
        let staff = stations.enumerated().map { index, station -> ServiceFrame.Worker in
            let order = visits.first {
                $0.server == station.cat.id && !$0.companion && (0..<8).contains(time - Double($0.batch.tick))
            }
            var point = station.point
            let job: ServiceFrame.Job
            if let order {
                let age = time - Double(order.batch.tick)
                if age < 2.75 {
                    job = order.batch.pastry ? .baking : .brewing
                } else if age < 5 {
                    job = .carrying
                    if !reduced { point = position(on: order.delivery, fraction: (age - 2.75) / 2.25) }
                } else if age < 5.5 {
                    job = .serving
                    if !reduced { point = order.delivery.last ?? point }
                } else {
                    job = .returning
                    if !reduced { point = position(on: order.delivery, fraction: (8 - age) / 2.5) }
                }
            } else if reduced {
                job = .idle
            } else {
                switch (Int(time) + index * 7) % 18 {
                case 1...2: job = .stretching
                case 7...8: job = .yawning
                case 13...15: job = .grooming
                default: job = .idle
                }
            }
            return .init(cat: station.cat, point: point, job: job, order: order)
        }
        var walks: [String: CGPoint] = [:]
        if !reduced {
            for arrival in arrivals where time < arrival.start + 2.65 {
                walks[arrival.id] = position(on: arrival.path, fraction: (time - arrival.start) / 2.65)
            }
        }
        return .init(guests: guests, staff: staff, beat: reduced ? 0 : Int(time * 5), activityWalks: walks)
    }

    /// Travel at a constant pixel speed around corners, including short final steps.
    private func position(on path: [CGPoint], fraction: Double) -> CGPoint {
        let segments = zip(path, path.dropFirst())
        let lengths = segments.map { hypot($1.x - $0.x, $1.y - $0.y) }
        var left = lengths.reduce(0, +) * min(1, max(0, fraction))
        for ((a, b), length) in zip(segments, lengths) where length > 0 {
            if left <= length {
                return CGPoint(x: a.x + (b.x - a.x) * left / length, y: a.y + (b.y - a.y) * left / length)
            }
            left -= length
        }
        return path.last ?? .zero
    }
}
