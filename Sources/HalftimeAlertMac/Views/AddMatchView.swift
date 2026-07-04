import SwiftUI

struct AddMatchView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MatchMonitorStore
    @State private var homeTeam = ""
    @State private var awayTeam = ""
    @State private var kickoffTime = Date()

    private var canAdd: Bool {
        !homeTeam.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !awayTeam.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section("比赛") {
                TextField("主队", text: $homeTeam)
                TextField("客队", text: $awayTeam)
                DatePicker("开球时间", selection: $kickoffTime)
            }

            Section {
                HStack {
                    Button("取消") {
                        dismiss()
                    }
                    Spacer()
                    Button("添加") {
                        store.addMatch(
                            homeTeam: homeTeam,
                            awayTeam: awayTeam,
                            kickoffTime: kickoffTime
                        )
                        dismiss()
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canAdd)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .padding(18)
    }
}
