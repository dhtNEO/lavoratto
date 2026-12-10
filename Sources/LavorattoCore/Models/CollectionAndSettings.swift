import Foundation
import SwiftData

@Model
public final class ProductCollection {
    public var id: UUID
    public var name: String
    public var subtitle: String
    public var plannedUnits: Int
    public var extraInvestmentCost: Double
    public var targetUnitPrice: Double
    public var accentHex: String
    public var symbolName: String
    @Attribute(.externalStorage) public var imageData: Data?
    public var isArchived: Bool
    public var createdAt: Date
    public var notes: String

    public init(
        id: UUID = UUID(),
        name: String,
        subtitle: String = "",
        plannedUnits: Int = 15,
        extraInvestmentCost: Double = 0,
        targetUnitPrice: Double = 95.0,
        accentHex: String = "#C47482",
        symbolName: String = "sparkles",
        imageData: Data? = nil,
        isArchived: Bool = false,
        createdAt: Date = Date(),
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.plannedUnits = plannedUnits
        self.extraInvestmentCost = extraInvestmentCost
        self.targetUnitPrice = targetUnitPrice
        self.accentHex = accentHex
        self.symbolName = symbolName
        self.imageData = imageData
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.notes = notes
    }
}

@Model
public final class AtelierSettings {
    public var id: UUID
    public var atelierName: String
    public var defaultWastePercentage: Double
    public var defaultPaymentFeePercentage: Double
    public var defaultTargetMarginPercentage: Double
    public var creativeBudgetModeRaw: String
    public var creativeBudgetValue: Double
    public var stagnantWarningDays: Int
    public var stagnantCriticalDays: Int
    public var championUsageThreshold: Int

    public init(
        id: UUID = UUID(),
        atelierName: String = "Lavoratto Fragrances",
        defaultWastePercentage: Double = 4.0,
        defaultPaymentFeePercentage: Double = 4.0,
        defaultTargetMarginPercentage: Double = 55.0,
        creativeBudgetMode: CreativeBudgetMode = .percentageOfProfit,
        creativeBudgetValue: Double = 15.0,
        stagnantWarningDays: Int = 30,
        stagnantCriticalDays: Int = 60,
        championUsageThreshold: Int = 5
    ) {
        self.id = id
        self.atelierName = atelierName
        self.defaultWastePercentage = defaultWastePercentage
        self.defaultPaymentFeePercentage = defaultPaymentFeePercentage
        self.defaultTargetMarginPercentage = defaultTargetMarginPercentage
        self.creativeBudgetModeRaw = creativeBudgetMode.rawValue
        self.creativeBudgetValue = creativeBudgetValue
        self.stagnantWarningDays = stagnantWarningDays
        self.stagnantCriticalDays = stagnantCriticalDays
        self.championUsageThreshold = championUsageThreshold
    }

    public var creativeBudgetMode: CreativeBudgetMode {
        get { CreativeBudgetMode(rawValue: creativeBudgetModeRaw) ?? .percentageOfProfit }
        set { creativeBudgetModeRaw = newValue.rawValue }
    }
}
