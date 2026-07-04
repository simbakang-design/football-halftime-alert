import Foundation

public struct APIFootballFixtureSummary: Equatable, Identifiable, Sendable {
    public let id: Int
    public let leagueName: String
    public let countryName: String
    public let homeTeam: String
    public let awayTeam: String
    public let kickoffTime: Date
    public let homeGoals: Int?
    public let awayGoals: Int?
    public let status: MatchStatus

    public init(
        id: Int,
        leagueName: String,
        countryName: String,
        homeTeam: String,
        awayTeam: String,
        kickoffTime: Date,
        homeGoals: Int?,
        awayGoals: Int?,
        status: MatchStatus
    ) {
        self.id = id
        self.leagueName = leagueName
        self.countryName = countryName
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.kickoffTime = kickoffTime
        self.homeGoals = homeGoals
        self.awayGoals = awayGoals
        self.status = status
    }

    public var title: String {
        "\(homeTeam) vs \(awayTeam)"
    }

    public var scoreline: String {
        guard let homeGoals, let awayGoals else { return "-:-" }
        return "\(homeGoals)-\(awayGoals)"
    }

    public var snapshot: MatchSnapshot {
        MatchSnapshot(
            id: id,
            homeTeam: homeTeam,
            awayTeam: awayTeam,
            homeGoals: homeGoals ?? 0,
            awayGoals: awayGoals ?? 0,
            status: status
        )
    }
}

struct APIFootballEnvelope: Decodable {
    let errors: APIFootballErrors
    let response: [APIFootballFixtureResponse]
}

struct APIFootballErrors: Decodable {
    let messages: [String]

    init(from decoder: Decoder) throws {
        if let array = try? [String](from: decoder) {
            messages = array
            return
        }

        if let dictionary = try? [String: String](from: decoder) {
            messages = dictionary.map { "\($0.key): \($0.value)" }.sorted()
            return
        }

        messages = []
    }
}

struct APIFootballFixtureResponse: Decodable {
    let fixture: APIFootballFixture
    let league: APIFootballLeague
    let teams: APIFootballTeams
    let goals: APIFootballGoals

    var summary: APIFootballFixtureSummary {
        APIFootballFixtureSummary(
            id: fixture.id,
            leagueName: league.name,
            countryName: league.country,
            homeTeam: teams.home.name,
            awayTeam: teams.away.name,
            kickoffTime: fixture.date,
            homeGoals: goals.home,
            awayGoals: goals.away,
            status: fixture.status.matchStatus
        )
    }
}

struct APIFootballFixture: Decodable {
    let id: Int
    let date: Date
    let status: APIFootballStatus
}

struct APIFootballStatus: Decodable {
    let long: String
    let short: String
    let elapsed: Int?

    var matchStatus: MatchStatus {
        switch short.uppercased() {
        case "TBD", "NS":
            .scheduled
        case "1H":
            .firstHalf
        case "HT":
            .halftime
        case "2H", "ET", "BT", "P":
            .secondHalf
        case "FT", "AET", "PEN":
            .fullTime
        default:
            .unknown(long.isEmpty ? short : long)
        }
    }
}

struct APIFootballLeague: Decodable {
    let name: String
    let country: String
}

struct APIFootballTeams: Decodable {
    let home: APIFootballTeam
    let away: APIFootballTeam
}

struct APIFootballTeam: Decodable {
    let name: String
}

struct APIFootballGoals: Decodable {
    let home: Int?
    let away: Int?
}
