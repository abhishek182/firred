import Foundation
import UserNotifications

/// Schedules 100% local macOS notifications reminding the user to run their monthly savings statement check-in.
public actor ReminderService {
    public static let shared = ReminderService()
    private let reminderIdentifier = "com.firred.monthly.checkin"

    public init() {}

    /// Requests local notification permission and schedules (or clears) the monthly check-in reminder.
    public func syncMonthlyReminder(enabled: Bool, dayOfMonth: Int) async {
        // UNUserNotificationCenter requires a valid app bundle identifier; skip safely in headless CLI/test runs
        guard Bundle.main.bundleIdentifier != nil else { return }

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])

        guard enabled else { return }

        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        var components = DateComponents()
        components.day = min(max(dayOfMonth, 1), 28)
        components.hour = 10
        components.minute = 0

        let content = UNMutableNotificationContent()
        content.title = "Firred Monthly Check-In"
        content.body = "1st-of-month ritual: upload your savings bank statements to refresh balances, CWR, and spending patterns."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: reminderIdentifier, content: content, trigger: trigger)
        try? await center.add(request)
    }
}
