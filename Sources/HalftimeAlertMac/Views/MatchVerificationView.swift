import HalftimeAlertKit
import SwiftUI

struct MatchVerificationView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MatchMonitorStore
    let match: LocalMatch

    @State private var searchDate: Date
    @State private var dayRadius = 1
    @State private var teamQuery: String
    @State private var results: [APIFootballFixtureSummary] = []
    @State private var isSearching = false
    @State private var message = "用你填写的队名和日期核对 API-Football 的真实 fixture。"

    init(store: MatchMonitorStore, match: LocalMatch) {
        self.store = store
        self.match = match
        _searchDate = State(initialValue: match.kickoffTime)
        _teamQuery = State(initialValue: "\(match.homeTeam) \(match.awayTeam)")
    }

    private var provider: APIFootballScoreProvider? {
        guard let resolution = APIKeyResolver.resolve() else {
            return nil
        }
        return APIFootballScoreProvider(apiKey: resolution.key)
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("你填写的信息") {
                    LabeledContent("主客队") {
                        Text(match.title)
                    }
                    LabeledContent("开球时间") {
                        Text(match.kickoffTime.formatted(date: .abbreviated, time: .shortened))
                    }
                }

                Section("核对条件") {
                    DatePicker("本机日期", selection: $searchDate, displayedComponents: .date)
                    TextField("球队关键词", text: $teamQuery)
                    Picker("搜索范围", selection: $dayRadius) {
                        Text("当天").tag(0)
                        Text("前后 1 天").tag(1)
                        Text("前后 2 天").tag(2)
                        Text("前后 3 天").tag(3)
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Button {
                            Task {
                                await search()
                            }
                        } label: {
                            Label(isSearching ? "搜索中" : "搜索候选比赛", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isSearching || provider == nil)

                        Button("关闭") {
                            dismiss()
                        }
                        .keyboardShortcut(.cancelAction)
                    }

                    if provider == nil {
                        Text("未检测到 API key。请先确认 Config/Secrets.xcconfig。")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }

                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .frame(height: 350)

            List(results) { fixture in
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(fixture.title)
                            .font(.headline)
                            .lineLimit(1)
                        Text("\(fixture.leagueName) · \(fixture.countryName)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(fixture.kickoffTime.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(timeDifferenceText(for: fixture))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(fixture.scoreline)
                            .font(.system(.title3, design: .rounded).weight(.semibold))
                            .monospacedDigit()
                    }
                    .frame(minWidth: 120, alignment: .trailing)

                    Button("关联这场") {
                        store.linkMatch(match.id, to: fixture)
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.vertical, 5)
            }
        }
        .frame(width: 820, height: 640)
        .task {
            await search()
        }
    }

    @MainActor
    private func search() async {
        guard let provider else {
            message = "未检测到 API key，无法核对真实比赛。"
            return
        }

        isSearching = true
        defer { isSearching = false }

        do {
            let searchResult = try await provider.searchFixtures(
                aroundLocalDate: searchDate,
                dayRadius: dayRadius,
                teamQuery: teamQuery
            )
            results = searchResult.fixtures
            message = messageText(
                count: results.count,
                diagnostics: searchResult.diagnostics
            )
        } catch {
            results = []
            message = "核对失败：\(error.localizedDescription)"
        }
    }

    private func messageText(count: Int, diagnostics: [String]) -> String {
        let summary = count == 0
            ? "没有找到候选比赛。英文队名通常更容易匹配。"
            : "找到 \(count) 个候选；请重点看队名、赛事和时间差。"
        let visibleDiagnostics = diagnostics
            .filter { !$0.isEmpty }
            .prefix(2)
            .joined(separator: " ")

        guard !visibleDiagnostics.isEmpty else {
            return summary
        }
        return "\(summary) 提示：\(visibleDiagnostics)"
    }

    private func timeDifferenceText(for fixture: APIFootballFixtureSummary) -> String {
        let minutes = Int((fixture.kickoffTime.timeIntervalSince(match.kickoffTime) / 60).rounded())
        if minutes == 0 {
            return "时间一致"
        }

        let absoluteMinutes = abs(minutes)
        if absoluteMinutes >= 60 {
            let hours = absoluteMinutes / 60
            let remainingMinutes = absoluteMinutes % 60
            let suffix = remainingMinutes == 0 ? "\(hours)小时" : "\(hours)小时\(remainingMinutes)分"
            return minutes > 0 ? "晚 \(suffix)" : "早 \(suffix)"
        }

        return minutes > 0 ? "晚 \(absoluteMinutes)分" : "早 \(absoluteMinutes)分"
    }
}
