import Foundation
import UserNotifications

extension Notification.Name {
    static let openWeeklyRitual = Notification.Name("lavoratto.openWeeklyRitual")
}

@MainActor
enum WeeklyReminderScheduler {
    private static let enabledKey = "lavoratto.weeklyReminder.enabled"
    private static let weekdayKey = "lavoratto.weeklyReminder.weekday"
    private static let hourKey = "lavoratto.weeklyReminder.hour"
    private static let minuteKey = "lavoratto.weeklyReminder.minute"
    private static let lastCompletedKey = "lavoratto.weeklyReminder.lastCompletedAt"
    private static let notificationId = "lavoratto.weekly.ritual"

    static var supportsSystemNotifications: Bool {
        Bundle.main.bundleIdentifier != nil && Bundle.main.bundleURL.pathExtension == "app"
    }

    static var isEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: enabledKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: enabledKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: enabledKey)
            syncSchedule()
        }
    }

    /// Calendar weekday: 1 = Domingo ... 6 = Sexta-feira ... 7 = Sábado
    static var weekday: Int {
        get {
            let stored = UserDefaults.standard.integer(forKey: weekdayKey)
            return (1...7).contains(stored) ? stored : 6
        }
        set {
            UserDefaults.standard.set(newValue, forKey: weekdayKey)
            syncSchedule()
        }
    }

    static var hour: Int {
        get {
            if UserDefaults.standard.object(forKey: hourKey) == nil { return 17 }
            return UserDefaults.standard.integer(forKey: hourKey)
        }
        set {
            UserDefaults.standard.set(max(0, min(23, newValue)), forKey: hourKey)
            syncSchedule()
        }
    }

    static var minute: Int {
        get {
            if UserDefaults.standard.object(forKey: minuteKey) == nil { return 0 }
            return UserDefaults.standard.integer(forKey: minuteKey)
        }
        set {
            UserDefaults.standard.set(max(0, min(59, newValue)), forKey: minuteKey)
            syncSchedule()
        }
    }

    static var lastCompletedAt: Date? {
        UserDefaults.standard.object(forKey: lastCompletedKey) as? Date
    }

    static func markCompleted(at date: Date = Date()) {
        UserDefaults.standard.set(date, forKey: lastCompletedKey)
    }

    static func isCompletedThisWeek(now: Date = Date()) -> Bool {
        guard let last = lastCompletedAt else { return false }
        return Calendar.current.isDate(last, equalTo: now, toGranularity: .weekOfYear)
    }

    static func isReminderDay(now: Date = Date()) -> Bool {
        Calendar.current.component(.weekday, from: now) == weekday
    }

    static func weekdayDisplayName(_ weekday: Int) -> String {
        switch weekday {
        case 1: return "Domingo"
        case 2: return "Segunda-feira"
        case 3: return "Terça-feira"
        case 4: return "Quarta-feira"
        case 5: return "Quinta-feira"
        case 6: return "Sexta-feira"
        case 7: return "Sábado"
        default: return "Sexta-feira"
        }
    }

    static func syncSchedule() {
        guard supportsSystemNotifications else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [notificationId])

        guard isEnabled else { return }

        let targetWeekday = weekday
        let targetHour = hour
        let targetMinute = minute
        let requestId = notificationId

        Task {
            do {
                let center = UNUserNotificationCenter.current()
                let granted = try await center.requestAuthorization(options: [.alert, .sound])
                guard granted else { return }

                let content = UNMutableNotificationContent()
                content.title = "Lavoratto Fragrances"
                content.body = "Vamos fechar a semana da Lavoratto em 2 minutinhos?"
                content.sound = .default

                var dateComponents = DateComponents()
                dateComponents.weekday = targetWeekday
                dateComponents.hour = targetHour
                dateComponents.minute = targetMinute

                let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
                let request = UNNotificationRequest(identifier: requestId, content: content, trigger: trigger)
                try await center.add(request)
            } catch {
                // Ignore notification scheduling errors if permission was denied or unavailable.
            }
        }
    }
}
