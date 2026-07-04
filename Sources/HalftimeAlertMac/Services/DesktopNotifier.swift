import Foundation
import UserNotifications

@MainActor
final class DesktopNotifier {
    @Published private(set) var authorizationStatusText = "通知权限尚未请求"

    func refreshAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            let status = settings.authorizationStatus
            Task { @MainActor in
                self?.authorizationStatusText = Self.text(for: status)
            }
        }
    }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { [weak self] _, _ in
            Task { @MainActor in
                self?.refreshAuthorizationStatus()
            }
        }
    }

    func notify(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "halftime-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    private static func text(for status: UNAuthorizationStatus) -> String {
        switch status {
        case .notDetermined:
            "通知权限尚未请求"
        case .denied:
            "通知权限已拒绝"
        case .authorized:
            "通知权限已开启"
        case .provisional:
            "通知权限为临时允许"
        case .ephemeral:
            "通知权限为临时会话"
        @unknown default:
            "通知权限状态未知"
        }
    }
}
