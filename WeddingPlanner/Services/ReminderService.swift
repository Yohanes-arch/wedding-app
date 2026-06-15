import Foundation
import UserNotifications

enum ReminderService {
    static func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .badge, .sound])
    }

    static func schedule(payment: PaymentSchedule) async {
        await requestAuthorizationIfNeeded()
        cancelPayment(id: payment.id)
        guard let triggerDate = triggerDate(for: payment.dueDate, preference: payment.reminder) else { return }

        let content = UNMutableNotificationContent()
        content.title = "Jadwal pembayaran"
        content.body = "\(payment.title) jatuh tempo \(AppFormatters.shortDate(payment.dueDate))"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: paymentIdentifier(payment.id),
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate), repeats: false)
        )
        try? await UNUserNotificationCenter.current().add(request)
    }

    static func schedule(checklistItem: ChecklistItem) async {
        await requestAuthorizationIfNeeded()
        cancelChecklist(id: checklistItem.id)
        guard let triggerDate = triggerDate(for: checklistItem.deadline, preference: checklistItem.reminder) else { return }

        let content = UNMutableNotificationContent()
        content.title = "Deadline checklist"
        content.body = "\(checklistItem.title) deadline \(AppFormatters.shortDate(checklistItem.deadline))"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: checklistIdentifier(checklistItem.id),
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate), repeats: false)
        )
        try? await UNUserNotificationCenter.current().add(request)
    }

    static func cancelPayment(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [paymentIdentifier(id)])
    }

    static func cancelChecklist(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [checklistIdentifier(id)])
    }

    private static func triggerDate(for dueDate: Date, preference: ReminderPreference) -> Date? {
        guard let daysBefore = preference.daysBeforeDueDate else { return nil }
        var trigger = Calendar.current.date(byAdding: .day, value: -daysBefore, to: dueDate) ?? dueDate
        trigger = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: trigger) ?? trigger
        return trigger > Date() ? trigger : nil
    }

    private static func paymentIdentifier(_ id: UUID) -> String {
        "payment-\(id.uuidString)"
    }

    private static func checklistIdentifier(_ id: UUID) -> String {
        "checklist-\(id.uuidString)"
    }
}
