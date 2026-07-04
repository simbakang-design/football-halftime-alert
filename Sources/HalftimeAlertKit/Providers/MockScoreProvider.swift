public struct MockScoreProvider: ScoreProvider {
    private let snapshots: [Int: MatchSnapshot]

    public init(snapshots: [Int: MatchSnapshot] = [:]) {
        self.snapshots = snapshots
    }

    public func snapshot(for fixtureID: Int) async throws -> MatchSnapshot {
        if let snapshot = snapshots[fixtureID] {
            return snapshot
        }

        return MatchSnapshot(
            id: fixtureID,
            homeTeam: "Home",
            awayTeam: "Away",
            homeGoals: 0,
            awayGoals: 0,
            status: .scheduled
        )
    }
}
