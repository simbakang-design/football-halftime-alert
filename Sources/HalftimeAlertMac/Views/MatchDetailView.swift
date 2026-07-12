import HalftimeAlertKit
import SwiftUI

struct MatchDetailView: View {
    @ObservedObject var store: MatchMonitorStore
    let match: LocalMatch
    @State private var isVerifyingMatch = false

    private var decision: HalftimeAlertDecision {
        store.decision(for: match)
    }

    var body: some View {
        Form {
            Section {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(match.title)
                            .font(.title2.weight(.semibold))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(match.kickoffTime.formatted(date: .abbreviated, time: .shortened))
                            if let leagueName = match.leagueName {
                                Text(leagueName)
                            }
                            if match.fixtureID != nil {
                                Text("时间已转换为 Mac 当前时区：\(TimeZone.current.identifier)")
                            }
                        }
                        .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(match.scoreline)
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
            }

            Section("比分") {
                Stepper(
                    "\(match.homeTeam): \(match.homeGoals)",
                    value: scoreBinding(home: true),
                    in: 0...12
                )
                Stepper(
                    "\(match.awayTeam): \(match.awayGoals)",
                    value: scoreBinding(home: false),
                    in: 0...12
                )
            }

            Section("比赛状态") {
                Picker("状态", selection: statusBinding) {
                    ForEach(MatchStatus.editableCases, id: \.self) { status in
                        Text(status.chineseName).tag(status)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("信息核对") {
                LabeledContent("真实比赛") {
                    if let fixtureID = match.fixtureID {
                        Label("已关联 #\(fixtureID)", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    } else {
                        Label("未关联", systemImage: "questionmark.circle")
                            .foregroundStyle(.orange)
                    }
                }

                Button {
                    isVerifyingMatch = true
                } label: {
                    Label("验证比赛信息", systemImage: "checkmark.magnifyingglass")
                }
            }

            Section("半场判断") {
                Label(
                    decision.shouldAlert ? "满足提醒条件" : "暂不提醒",
                    systemImage: decision.shouldAlert ? "bell.badge.fill" : "bell.slash"
                )
                .font(.headline)
                .foregroundStyle(decision.shouldAlert ? .green : .secondary)

                Text(decision.reason)
                    .foregroundStyle(.secondary)

                Button {
                    Task {
                        await store.checkMatch(match.id)
                    }
                } label: {
                    Label("立即检查这场", systemImage: "play.circle")
                }
                .buttonStyle(.borderedProminent)
            }

            Section {
                Button(role: .destructive) {
                    store.removeMatch(match.id)
                } label: {
                    Label("取消追踪这场", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .padding(.horizontal, 18)
        .navigationTitle("比赛详情")
        .sheet(isPresented: $isVerifyingMatch) {
            MatchVerificationView(store: store, match: match)
        }
    }

    private func scoreBinding(home: Bool) -> Binding<Int> {
        Binding {
            home ? match.homeGoals : match.awayGoals
        } set: { newValue in
            store.updateScore(
                for: match.id,
                homeGoals: home ? newValue : match.homeGoals,
                awayGoals: home ? match.awayGoals : newValue
            )
        }
    }

    private var statusBinding: Binding<MatchStatus> {
        Binding {
            match.status
        } set: { newValue in
            store.updateStatus(for: match.id, status: newValue)
        }
    }
}
