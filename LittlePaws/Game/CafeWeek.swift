import Foundation

struct CafeWeek: Identifiable, Sendable {
    var id: Int
    var days: [DayReport]
    var revenue: Int { total(\.revenue) }
    var costs: Int { revenue - total(\.profit) }
    var support: Int { days.reduce(0) { $0 + $1.grant + ($1.reward ?? 0) } }
    var net: Int { revenue - costs + support }
    func total(_ key: KeyPath<DayReport, Int>) -> Int {
        days.reduce(0) { $0 + $1[keyPath: key] }
    }
}

extension GameState {
    /// Include this evening immediately, then use the archived copy with
    /// confirmed overnight compost once the next morning starts.
    var weeks: [CafeWeek] {
        let reports = history + (phase == .review ? [report] : [])
        let groups = Dictionary(grouping: reports) { ($0.day - 1) / 7 + 1 }
        return groups.map { CafeWeek(id: $0.key, days: $0.value) }.sorted { $0.id > $1.id }
    }

    mutating func postNotice(_ period: Rush) -> String? {
        guard phase == .preparation, report.notice == nil else { return "One local notice per café day." }
        guard coins >= DayReport.noticePrice else { return "Save \(DayReport.noticePrice) coins for a notice." }
        coins -= DayReport.noticePrice
        report.notice = period
        return nil
    }
}

extension DayReport {
    static let noticePrice = 24
    var publicity: Int { notice == nil ? 0 : Self.noticePrice }
    var net: Int { profit + grant + (reward ?? 0) }
}
