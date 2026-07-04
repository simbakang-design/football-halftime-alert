import Foundation
import HalftimeAlertKit

struct LocalMatch: Identifiable, Equatable {
    let id: UUID
    var fixtureID: Int?
    var leagueName: String?
    var homeTeam: String
    var awayTeam: String
    var kickoffTime: Date
    var homeGoals: Int
    var awayGoals: Int
    var status: MatchStatus
    var hasAlertedAtHalftime: Bool
    var lastCheckedAt: Date?

    init(
        id: UUID = UUID(),
        fixtureID: Int? = nil,
        leagueName: String? = nil,
        homeTeam: String,
        awayTeam: String,
        kickoffTime: Date,
        homeGoals: Int = 0,
        awayGoals: Int = 0,
        status: MatchStatus = .scheduled,
        hasAlertedAtHalftime: Bool = false,
        lastCheckedAt: Date? = nil
    ) {
        self.id = id
        self.fixtureID = fixtureID
        self.leagueName = leagueName
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.kickoffTime = kickoffTime
        self.homeGoals = homeGoals
        self.awayGoals = awayGoals
        self.status = status
        self.hasAlertedAtHalftime = hasAlertedAtHalftime
        self.lastCheckedAt = lastCheckedAt
    }

    var snapshot: MatchSnapshot {
        MatchSnapshot(
            id: fixtureID ?? abs(id.hashValue),
            homeTeam: homeTeam,
            awayTeam: awayTeam,
            homeGoals: homeGoals,
            awayGoals: awayGoals,
            status: status
        )
    }

    var title: String {
        "\(homeTeam) vs \(awayTeam)"
    }

    var scoreline: String {
        "\(homeGoals)-\(awayGoals)"
    }
}

extension MatchStatus {
    static let editableCases: [MatchStatus] = [
        .scheduled,
        .firstHalf,
        .halftime,
        .secondHalf,
        .fullTime
    ]

    var chineseName: String {
        switch self {
        case .scheduled:
            "未开赛"
        case .firstHalf:
            "上半场"
        case .halftime:
            "中场"
        case .secondHalf:
            "下半场"
        case .fullTime:
            "完场"
        case let .unknown(rawValue):
            rawValue.isEmpty ? "未知" : rawValue
        }
    }
}
