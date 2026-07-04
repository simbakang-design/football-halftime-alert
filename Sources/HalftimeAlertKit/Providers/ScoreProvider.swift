public protocol ScoreProvider: Sendable {
    func snapshot(for fixtureID: Int) async throws -> MatchSnapshot
}
