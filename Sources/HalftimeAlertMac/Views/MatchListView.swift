import SwiftUI

struct MatchListView: View {
    @ObservedObject var store: MatchMonitorStore

    var body: some View {
        List(selection: $store.selectedMatchID) {
            Section("今晚监控") {
                ForEach(store.matches) { match in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(match.title)
                                .font(.headline)
                                .lineLimit(1)
                            Spacer()
                            Text(match.scoreline)
                                .font(.system(.body, design: .rounded).weight(.semibold))
                                .monospacedDigit()
                        }

                        HStack(spacing: 8) {
                            Label(match.status.chineseName, systemImage: iconName(for: match))
                            if match.fixtureID != nil {
                                Label("真实比分", systemImage: "network")
                            }
                            Text(decisionLabel(for: match))
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 5)
                    .tag(match.id)
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom) {
            Text(store.lastSystemMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.bar)
        }
    }

    private func iconName(for match: LocalMatch) -> String {
        if match.hasAlertedAtHalftime {
            return "bell.fill"
        }
        return match.status == .halftime ? "pause.circle" : "clock"
    }

    private func decisionLabel(for match: LocalMatch) -> String {
        let decision = store.decision(for: match)
        return decision.shouldAlert ? "会提醒" : "不提醒"
    }
}
