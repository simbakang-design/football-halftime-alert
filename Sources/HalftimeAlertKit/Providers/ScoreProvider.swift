public protocol ScoreProvider {
    func snapshot(for fixtureID: Int) async throws -> MatchSnapshot
}
