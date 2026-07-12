import Foundation
import HalftimeAlertKit

@MainActor
final class MatchMonitorStore: ObservableObject {
    @Published var matches: [LocalMatch]
    @Published var selectedMatchID: LocalMatch.ID?
    @Published var lastSystemMessage = "本地 MVP 已就绪"

    let notifier: DesktopNotifier
    private let apiProvider: APIFootballScoreProvider?

    init(notifier: DesktopNotifier) {
        self.notifier = notifier
        self.apiProvider = Self.makeAPIProvider()
        self.matches = Self.seedMatches
        self.selectedMatchID = matches.first?.id
        notifier.refreshAuthorizationStatus()
    }

    var selectedMatch: LocalMatch? {
        guard let selectedMatchID else { return nil }
        return matches.first { $0.id == selectedMatchID }
    }

    func addMatch(homeTeam: String, awayTeam: String, kickoffTime: Date) {
        let match = LocalMatch(
            homeTeam: homeTeam.trimmingCharacters(in: .whitespacesAndNewlines),
            awayTeam: awayTeam.trimmingCharacters(in: .whitespacesAndNewlines),
            kickoffTime: kickoffTime
        )
        matches.insert(match, at: 0)
        selectedMatchID = match.id
        lastSystemMessage = "已添加 \(match.title)"
    }

    func trackFixture(_ fixture: APIFootballFixtureSummary) {
        if let existing = matches.first(where: { $0.fixtureID == fixture.id }) {
            selectedMatchID = existing.id
            lastSystemMessage = "这场比赛已经在追踪列表中"
            return
        }

        let match = LocalMatch(
            fixtureID: fixture.id,
            leagueName: fixture.leagueName,
            homeTeam: fixture.homeTeam,
            awayTeam: fixture.awayTeam,
            kickoffTime: fixture.kickoffTime,
            homeGoals: fixture.homeGoals ?? 0,
            awayGoals: fixture.awayGoals ?? 0,
            status: fixture.status
        )
        matches.insert(match, at: 0)
        selectedMatchID = match.id
        lastSystemMessage = "正在追踪 \(match.title)"
    }

    func linkMatch(_ matchID: LocalMatch.ID, to fixture: APIFootballFixtureSummary) {
        mutate(matchID) { match in
            match.fixtureID = fixture.id
            match.leagueName = fixture.leagueName
            match.homeTeam = fixture.homeTeam
            match.awayTeam = fixture.awayTeam
            match.kickoffTime = fixture.kickoffTime
            match.homeGoals = fixture.homeGoals ?? 0
            match.awayGoals = fixture.awayGoals ?? 0
            match.status = fixture.status
            match.hasAlertedAtHalftime = false
        }
        selectedMatchID = matchID
        lastSystemMessage = "已关联真实比赛：\(fixture.title)"
    }

    func removeMatch(_ matchID: LocalMatch.ID) {
        guard let index = matches.firstIndex(where: { $0.id == matchID }) else { return }
        let removedTitle = matches[index].title
        matches.remove(at: index)
        selectedMatchID = matches.first?.id
        lastSystemMessage = "已取消追踪 \(removedTitle)"
    }

    func clearAllMatches() {
        matches.removeAll()
        selectedMatchID = nil
        lastSystemMessage = "已清空所有追踪比赛"
    }

    func updateScore(for matchID: LocalMatch.ID, homeGoals: Int, awayGoals: Int) {
        mutate(matchID) { match in
            match.homeGoals = max(0, homeGoals)
            match.awayGoals = max(0, awayGoals)
        }
    }

    func updateStatus(for matchID: LocalMatch.ID, status: MatchStatus) {
        mutate(matchID) { match in
            if match.status != .halftime && status == .halftime {
                match.hasAlertedAtHalftime = false
            }
            match.status = status
        }
    }

    func checkAllMatches() async {
        for id in matches.map(\.id) {
            await checkMatch(id)
        }
    }

    func checkMatch(_ matchID: LocalMatch.ID) async {
        guard let index = matches.firstIndex(where: { $0.id == matchID }) else { return }
        await refreshMatchIfPossible(at: index)

        guard let refreshedIndex = matches.firstIndex(where: { $0.id == matchID }) else { return }
        matches[refreshedIndex].lastCheckedAt = Date()

        let decision = HalftimeAlertRule.evaluate(
            matches[refreshedIndex].snapshot,
            alreadyAlerted: matches[refreshedIndex].hasAlertedAtHalftime
        )

        if decision.shouldAlert {
            matches[refreshedIndex].hasAlertedAtHalftime = true
            notifier.notify(
                title: "中场值得起床：\(matches[refreshedIndex].scoreline)",
                body: "\(matches[refreshedIndex].title) 半场差距不超过 1 球。"
            )
        }

        lastSystemMessage = decision.reason
    }

    func decision(for match: LocalMatch) -> HalftimeAlertDecision {
        HalftimeAlertRule.evaluate(match.snapshot, alreadyAlerted: match.hasAlertedAtHalftime)
    }

    private func mutate(_ matchID: LocalMatch.ID, update: (inout LocalMatch) -> Void) {
        guard let index = matches.firstIndex(where: { $0.id == matchID }) else { return }
        update(&matches[index])
        matches[index].lastCheckedAt = Date()
    }

    private func refreshMatchIfPossible(at index: Int) async {
        guard let fixtureID = matches[index].fixtureID else {
            return
        }

        guard let apiProvider else {
            lastSystemMessage = "未检测到 API key，保留手动比分"
            return
        }

        do {
            let snapshot = try await apiProvider.snapshot(for: fixtureID)
            matches[index].homeGoals = snapshot.homeGoals
            matches[index].awayGoals = snapshot.awayGoals
            matches[index].status = snapshot.status
            matches[index].lastCheckedAt = Date()
        } catch {
            lastSystemMessage = "刷新真实比分失败：\(error.localizedDescription)"
        }
    }

    private static func makeAPIProvider() -> APIFootballScoreProvider? {
        guard let resolution = APIKeyResolver.resolve() else {
            return nil
        }
        return APIFootballScoreProvider(apiKey: resolution.key)
    }

    private static var seedMatches: [LocalMatch] {
        []
    }
}
