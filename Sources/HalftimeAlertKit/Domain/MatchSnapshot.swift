public struct MatchSnapshot: Equatable, Identifiable, Sendable {
    public let id: Int
    public let homeTeam: String
    public let awayTeam: String
    public let homeGoals: Int
    public let awayGoals: Int
    public let status: MatchStatus

    public init(
        id: Int,
        homeTeam: String,
        awayTeam: String,
        homeGoals: Int,
        awayGoals: Int,
        status: MatchStatus
    ) {
        self.id = id
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.homeGoals = homeGoals
        self.awayGoals = awayGoals
        self.status = status
    }

    public var goalDifference: Int {
        abs(homeGoals - awayGoals)
    }
}
