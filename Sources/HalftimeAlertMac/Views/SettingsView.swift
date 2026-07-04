import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    private var keyResolution: APIKeyResolution? {
        APIKeyResolver.resolve()
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 14) {
            Form {
                Section("API-Football") {
                    LabeledContent("API Key") {
                        Label(APIKeyResolver.statusText, systemImage: keyResolution == nil ? "exclamationmark.triangle" : "checkmark.seal.fill")
                            .foregroundStyle(keyResolution == nil ? .orange : .green)
                    }

                    if let keyResolution {
                        LabeledContent("来源") {
                            Text(keyResolution.sourceDescription)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text("app 会优先读取运行环境变量；如果没有，再读取本地 Config/Secrets.xcconfig。源码和 Git 提交不会包含真实 key。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("提醒规则") {
                    Text("只有比赛状态为中场，且双方比分差为 0 或 1 时才会提醒。比分差达到 2 球或更多时保持安静。")
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)

            Button("关闭") {
                dismiss()
            }
            .keyboardShortcut(.cancelAction)
        }
    }
}
