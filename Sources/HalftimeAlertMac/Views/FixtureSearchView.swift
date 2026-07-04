import HalftimeAlertKit
import SwiftUI

struct FixtureSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MatchMonitorStore

    @State private var searchDate = Date()
    @State private var teamQuery = ""
    @State private var results: [APIFootballFixtureSummary] = []
    @State private var isSearching = false
    @State private var message = "选择你的本机日期，输入英文球队关键词会更准确。"

    private var provider: APIFootballScoreProvider? {
        guard let key = ProcessInfo.processInfo.environment["API_FOOTBALL_KEY"]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !key.isEmpty
        else {
            return nil
        }
        return APIFootballScoreProvider(apiKey: key)
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("搜索真实比赛") {
                    DatePicker("比赛日期", selection: $searchDate, displayedComponents: .date)
                    TextField("球队关键词，例如 Arsenal 或 Real Madrid", text: $teamQuery)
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
                        Text("未检测到 API key。请确认 Config/Secrets.xcconfig 中已经配置 API_FOOTBALL_KEY，并从脚本启动 app。")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }

                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .frame(height: 220)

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
            results = try await provider.searchFixtures(localDate: searchDate, teamQuery: teamQuery)
            message = results.isEmpty ? "没有找到匹配比赛。" : "找到 \(results.count) 场，时间已按 Mac 当前时区显示。"
        } catch {
            results = []
            message = "搜索失败：\(error.localizedDescription)"
        }
    }
}
