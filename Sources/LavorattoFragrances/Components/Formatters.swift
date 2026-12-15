import Foundation
import LavorattoCore

@MainActor
enum AtelierFormat {
    private static let brlFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.numberStyle = .currency
        f.currencyCode = "BRL"
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    private static let decimalFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 0
        return f
    }()

    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "MMMM 'de' yyyy"
        return f
    }()

    private static let shortDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "dd/MM/yyyy"
        return f
    }()

    static func brl(_ value: Double) -> String {
        let safe = value.isFinite ? value : 0
        return brlFormatter.string(from: NSNumber(value: safe)) ?? "R$ 0,00"
    }

    static func unitCost(_ value: Double, unit: MeasurementUnit) -> String {
        let safe = value.isFinite ? value : 0
        let formatted = String(format: "%.3f", safe).replacingOccurrences(of: ".", with: ",")
        return "R$ \(formatted)/\(unit.shortLabel)"
    }

    static func quantity(_ value: Double, unit: MeasurementUnit) -> String {
        let safe = value.isFinite ? value : 0
        let number = decimalFormatter.string(from: NSNumber(value: safe)) ?? "\(safe)"
        return "\(number) \(unit.shortLabel)"
    }

    static func percent(_ value: Double) -> String {
        let safe = value.isFinite ? value : 0
        let number = decimalFormatter.string(from: NSNumber(value: safe)) ?? "\(safe)"
        return "\(number)%"
    }

    static func monthYear(_ date: Date) -> String {
        monthFormatter.string(from: date).capitalized
    }

    static func shortDate(_ date: Date) -> String {
        shortDateFormatter.string(from: date)
    }

    static func relativeDays(_ days: Int) -> String {
        if days == 0 { return "Hoje" }
        if days == 1 { return "Ontem" }
        return "há \(days) dias"
    }
}
