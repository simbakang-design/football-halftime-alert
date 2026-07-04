import SwiftUI

struct SettingsView: View {
    private var hasAPIKey: Bool {
        guard let key = ProcessInfo.processInfo.environment["API_FOOTBALL_KEY"] else {
            return false
        }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section("API-Football") {
                LabeledContent("API Key") {
                    Label(hasAPIKey ? "已配置" : "未检测到", systemImage: hasAPIKey ? "checkmark.seal.fill" : "exclamationmark.triangle")
                        .foregroundStyle(hasAPIKey ? .green : .orange)
                }

                Text("本地 macOS MVP 会通过运行脚本读取 Config/Secrets.xcconfig，并把 key 放入进程环境变量；源码和 Git 提交不会包含真实 key。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("提醒规则") {
                Text("只有比赛状态为中场，且双方比分差为 0 或 1 时才会提醒。比分差达到 2 球或更多时保持安静。")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
