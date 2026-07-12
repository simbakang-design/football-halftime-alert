import HalftimeAlertKit
import SwiftUI

struct FixtureSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MatchMonitorStore

    @State private var searchDate = Date()
    @State private var dayRadius = 2
    @State private var teamQuery = ""
    @State private var results: [APIFootballFixtureSummary] = []
    @State private var isSearching = false
    @State private var message = "输入球队名称和大致日期，app 会列出前后范围内所有候选比赛。"

    private var provider: APIFootballScoreProvider? {
        guard let resolution = APIKeyResolver.resolve() else {
            return nil
        }
        return APIFootballScoreProvider(apiKey: resolution.key)
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("搜索真实比赛") {
                    TextField("球队关键词，例如 France Spain", text: $teamQuery)
                    DatePicker("大致日期", selection: $searchDate, displayedComponents: .date)
                    Picker("搜索范围", selection: $dayRadius) {
                        Text("当天").tag(0)
                        Text("前后 1 天").tag(1)
                        Text("前后 2 天").tag(2)
                        Text("前后 3 天").tag(3)
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Text("显示时区")
                        Spacer()
                        Text(TimeZone.current.identifier)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button {
                        Task {
                            await search()
                        }
                    } label: {
                        Label(isSearching ? "搜索中" : "搜索", systemImage: "magnifyingglass")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isSearching || provider == nil)

                    if provider == nil {
                        Text("未检测到 API key。请确认 Config/Secrets.xcconfig 中已经配置 API_FOOTBALL_KEY。")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }

                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .frame(height: 270)

            List(results) { fixture in
                HStack(alignment: .center, spacing: 12) {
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

                    Text(fixture.scoreline)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .monospacedDigit()
                        .frame(minWidth: 54, alignment: .trailing)

                    Button("追踪") {
                        store.trackFixture(fixture)
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.vertical, 5)
            }
            .frame(minHeight: 320)
        }
        .frame(width: 760, height: 580)
        .onAppear {
            if provider == nil {
                message = "未检测到 API key，无法搜索真实比赛。"
            }
        }
    }

    @MainActor
    private func search() async {
        guard let provider else {
            message = "未检测到 API key，无法搜索真实比赛。"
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
            message = "搜索失败：\(error.localizedDescription)"
        }
    }

    private func messageText(count: Int, diagnostics: [String]) -> String {
        let summary = count == 0
            ? "没有找到候选比赛。"
            : "找到 \(count) 场候选比赛，时间已按 Mac 当前时区显示。"
        let visibleDiagnostics = diagnostics
            .filter { !$0.isEmpty }
            .prefix(2)
            .joined(separator: " ")

        guard !visibleDiagnostics.isEmpty else {
            return summary
        }
        return "\(summary) 提示：\(visibleDiagnostics)"
    }
}
