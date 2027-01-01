import Foundation
import Observation
import UserNotifications

/// Decides when a mic's battery is worth a warning: once at 20%, once more at 10%, then not again
/// until it has been charged.
struct LowBatteryTracker {
    static let thresholds = [10, 20]
    /// Above the highest threshold, so a reading that wavers around 20% doesn't warn twice.
    static let rechargedLevel = 25

    /// The lowest threshold each mic has been warned about, by transmitter index.
    private var warned: [Int: Int] = [:]

    /// The mics that need a warning now.
    mutating func newWarnings(for transmitters: [Transmitter]) -> [Transmitter] {
        transmitters.filter { mic in
            guard mic.isConnected else { return false }
            if mic.battery >= Self.rechargedLevel { warned[mic.index] = nil }
            guard let threshold = Self.thresholds.first(where: { mic.battery <= $0 }),
                  threshold < warned[mic.index] ?? .max else { return false }
            warned[mic.index] = threshold
            return true
        }
    }
}

/// Posts a notification when a mic's battery runs low. Off until the user turns it on, which is
/// when macOS asks for permission.
@MainActor
@Observable
final class LowBatteryAlerts: NSObject, UNUserNotificationCenterDelegate {
    private static let storageKey = "lowBatteryAlerts"

    private(set) var isEnabled = UserDefaults.standard.bool(forKey: storageKey)
    /// Why alerts couldn't be turned on.
    private(set) var permissionError: String?

    @ObservationIgnored private var tracker = LowBatteryTracker()

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func setEnabled(_ enabled: Bool) async {
        let allowed = enabled ? await Self.requestPermission() : false
        permissionError = enabled && !allowed ? "Allow LarkBar in System Settings → Notifications first." : nil
        isEnabled = allowed
        UserDefaults.standard.set(allowed, forKey: Self.storageKey)
        // Warn about mics that are already low when alerts are turned on.
        tracker = LowBatteryTracker()
    }

    func check(_ transmitters: [Transmitter]) {
        guard isEnabled else { return }
        for mic in tracker.newWarnings(for: transmitters) {
            let content = UNMutableNotificationContent()
            content.title = "\(mic.name) battery is low"
            content.body = "\(mic.battery)% left."
            content.sound = .default
            // One identifier per mic, so the 10% warning replaces the 20% one.
            let request = UNNotificationRequest(identifier: "low-battery-\(mic.index)", content: content, trigger: nil)
            UNUserNotificationCenter.current().add(request)
        }
    }

    private nonisolated static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    // MARK: UNUserNotificationCenterDelegate

    // macOS hides an app's own notifications while it's active, which LarkBar is with its menu open.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
