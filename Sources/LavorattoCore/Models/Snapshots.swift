import Foundation

public struct IngredientUsageSlice: Codable, Sendable, Equatable {
    public var ingredientId: UUID
    public var ingredientName: String
    public var quantityPerUnit: Double

    public init(ingredientId: UUID, ingredientName: String, quantityPerUnit: Double) {
        self.ingredientId = ingredientId
        self.ingredientName = ingredientName
        self.quantityPerUnit = quantityPerUnit
    }
}

public struct IngredientSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let name: String
    public let category: IngredientCategory
    public let unit: MeasurementUnit
    public let stockQuantity: Double
    public let minimumStock: Double
    public let averageUnitCost: Double
    public let supplierName: String
    public let isNoveltyPurchase: Bool
    public let createdAt: Date
    public let lastPurchasedAt: Date?
    public let lastUsedAt: Date?
    public let usageCount: Int
    public let totalUsedUnits: Double

    public init(
        id: UUID,
        name: String,
        category: IngredientCategory,
        unit: MeasurementUnit,
        stockQuantity: Double,
        minimumStock: Double,
        averageUnitCost: Double,
        supplierName: String = "",
        isNoveltyPurchase: Bool = false,
        createdAt: Date = Date(),
        lastPurchasedAt: Date? = nil,
        lastUsedAt: Date? = nil,
        usageCount: Int = 0,
        totalUsedUnits: Double = 0
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.unit = unit
        self.stockQuantity = stockQuantity
        self.minimumStock = minimumStock
        self.averageUnitCost = averageUnitCost
        self.supplierName = supplierName
        self.isNoveltyPurchase = isNoveltyPurchase
        self.createdAt = createdAt
        self.lastPurchasedAt = lastPurchasedAt
        self.lastUsedAt = lastUsedAt
        self.usageCount = usageCount
        self.totalUsedUnits = totalUsedUnits
    }

    public var stockValue: Double {
        max(0, stockQuantity) * max(0, averageUnitCost)
    }

    public func daysSinceLastActivity(now: Date = Date()) -> Int {
        let referenceDate = lastUsedAt ?? lastPurchasedAt ?? createdAt
        return max(0, Calendar.current.dateComponents([.day], from: referenceDate, to: now).day ?? 0)
    }
}

public struct FormulaItemSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let ingredientId: UUID
    public let ingredientName: String
    public let slotRole: FormulaSlotRole
    public let quantity: Double

    public init(
        id: UUID,
        ingredientId: UUID,
        ingredientName: String,
        slotRole: FormulaSlotRole,
        quantity: Double
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.ingredientName = ingredientName
        self.slotRole = slotRole
        self.quantity = quantity
    }
}

public struct FormulaSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let name: String
    public let productType: ProductType
    public let volumeLabel: String
    public let wastePercentage: Double
    public let targetMarginPercentage: Double
    public let wholesaleDiscountPercentage: Double
    public let items: [FormulaItemSnapshot]

    public init(
        id: UUID,
        name: String,
        productType: ProductType,
        volumeLabel: String = "",
        wastePercentage: Double = 4.0,
        targetMarginPercentage: Double = 55.0,
        wholesaleDiscountPercentage: Double = 25.0,
        items: [FormulaItemSnapshot]
    ) {
        self.id = id
        self.name = name
        self.productType = productType
        self.volumeLabel = volumeLabel
        self.wastePercentage = wastePercentage
        self.targetMarginPercentage = targetMarginPercentage
        self.wholesaleDiscountPercentage = wholesaleDiscountPercentage
        self.items = items
    }
}

public struct ReadyStockSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let productName: String
    public let customizationSummary: String
    public let productType: ProductType
    public let formulaId: UUID?
    public let collectionId: UUID?
    public let quantityAvailable: Int
    public let unitCost: Double
    public let regularSalePrice: Double
    public let producedAt: Date

    public init(
        id: UUID,
        productName: String,
        customizationSummary: String = "",
        productType: ProductType = .homeSpray,
        formulaId: UUID? = nil,
        collectionId: UUID? = nil,
        quantityAvailable: Int,
        unitCost: Double,
        regularSalePrice: Double,
        producedAt: Date = Date()
    ) {
        self.id = id
        self.productName = productName
        self.customizationSummary = customizationSummary
        self.productType = productType
        self.formulaId = formulaId
        self.collectionId = collectionId
        self.quantityAvailable = quantityAvailable
        self.unitCost = unitCost
        self.regularSalePrice = regularSalePrice
        self.producedAt = producedAt
    }

    public var totalIdleCost: Double {
        Double(max(0, quantityAvailable)) * max(0, unitCost)
    }

    public func ageDays(now: Date = Date()) -> Int {
        max(0, Calendar.current.dateComponents([.day], from: producedAt, to: now).day ?? 0)
    }
}

public struct CollectionSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let name: String
    public let subtitle: String
    public let plannedUnits: Int
    public let extraInvestmentCost: Double
    public let targetUnitPrice: Double
    public let accentHex: String
    public let symbolName: String
    public let isArchived: Bool
    public let createdAt: Date

    public init(
        id: UUID,
        name: String,
        subtitle: String = "",
        plannedUnits: Int = 15,
        extraInvestmentCost: Double = 0,
        targetUnitPrice: Double = 95,
        accentHex: String = "#C47482",
        symbolName: String = "sparkles",
        isArchived: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.plannedUnits = plannedUnits
        self.extraInvestmentCost = extraInvestmentCost
        self.targetUnitPrice = targetUnitPrice
        self.accentHex = accentHex
        self.symbolName = symbolName
        self.isArchived = isArchived
        self.createdAt = createdAt
    }
}

public struct OrderSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let customerName: String
    public let productName: String
    public let customizationSummary: String
    public let formulaId: UUID?
    public let readyStockItemId: UUID?
    public let collectionId: UUID?
    public let quantity: Int
    public let unitCost: Double
    public let unitSalePrice: Double
    public let discountAmount: Double
    public let paymentFeePercentage: Double
    public let channel: SalesChannel
    public let kind: OrderKind
    public let status: OrderStatus
    public let orderedAt: Date
    public let deliveredAt: Date?

    public init(
        id: UUID,
        customerName: String = "Cliente",
        productName: String,
        customizationSummary: String = "",
        formulaId: UUID? = nil,
        readyStockItemId: UUID? = nil,
        collectionId: UUID? = nil,
        quantity: Int = 1,
        unitCost: Double,
        unitSalePrice: Double,
        discountAmount: Double = 0,
        paymentFeePercentage: Double = 4.0,
        channel: SalesChannel = .whatsapp,
        kind: OrderKind = .madeToOrder,
        status: OrderStatus = .delivered,
        orderedAt: Date = Date(),
        deliveredAt: Date? = nil
    ) {
        self.id = id
        self.customerName = customerName
        self.productName = productName
        self.customizationSummary = customizationSummary
        self.formulaId = formulaId
        self.readyStockItemId = readyStockItemId
        self.collectionId = collectionId
        self.quantity = quantity
        self.unitCost = unitCost
        self.unitSalePrice = unitSalePrice
        self.discountAmount = discountAmount
        self.paymentFeePercentage = paymentFeePercentage
        self.channel = channel
        self.kind = kind
        self.status = status
        self.orderedAt = orderedAt
        self.deliveredAt = deliveredAt
    }

    public var grossAmount: Double {
        max(0, Double(max(0, quantity)) * max(0, unitSalePrice) - max(0, discountAmount))
    }

    public var feeAmount: Double {
        grossAmount * (max(0, paymentFeePercentage) / 100.0)
    }

    public var netRevenueAfterFees: Double {
        max(0, grossAmount - feeAmount)
    }

    public var totalCOGS: Double {
        Double(max(0, quantity)) * max(0, unitCost)
    }

    public var netProfit: Double {
        netRevenueAfterFees - totalCOGS
    }

    public var effectiveDate: Date {
        deliveredAt ?? orderedAt
    }
}

public struct PurchaseSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let ingredientId: UUID
    public let ingredientName: String
    public let category: IngredientCategory
    public let totalCost: Double
    public let purchasedAt: Date
    public let isNoveltySpend: Bool
    public let collectionId: UUID?

    public init(
        id: UUID,
        ingredientId: UUID,
        ingredientName: String,
        category: IngredientCategory,
        totalCost: Double,
        purchasedAt: Date = Date(),
        isNoveltySpend: Bool = false,
        collectionId: UUID? = nil
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.ingredientName = ingredientName
        self.category = category
        self.totalCost = totalCost
        self.purchasedAt = purchasedAt
        self.isNoveltySpend = isNoveltySpend
        self.collectionId = collectionId
    }
}

public struct ExpenseSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let title: String
    public let category: ExpenseCategory
    public let amount: Double
    public let date: Date

    public init(
        id: UUID,
        title: String,
        category: ExpenseCategory,
        amount: Double,
        date: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.amount = amount
        self.date = date
    }
}

public struct SampleUsageSnapshot: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let ingredientId: UUID
    public let ingredientName: String
    public let unit: MeasurementUnit
    public let quantityUsed: Double
    public let estimatedCost: Double
    public let reason: SampleUsageReason
    public let date: Date
    public let notes: String

    public init(
        id: UUID,
        ingredientId: UUID,
        ingredientName: String,
        unit: MeasurementUnit,
        quantityUsed: Double,
        estimatedCost: Double,
        reason: SampleUsageReason,
        date: Date = Date(),
        notes: String = ""
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.ingredientName = ingredientName
        self.unit = unit
        self.quantityUsed = quantityUsed
        self.estimatedCost = estimatedCost
        self.reason = reason
        self.date = date
        self.notes = notes
    }
}

public struct SettingsSnapshot: Sendable, Hashable {
    public let atelierName: String
    public let defaultWastePercentage: Double
    public let defaultPaymentFeePercentage: Double
    public let defaultTargetMarginPercentage: Double
    public let creativeBudgetMode: CreativeBudgetMode
    public let creativeBudgetValue: Double
    public let stagnantWarningDays: Int
    public let stagnantCriticalDays: Int
    public let championUsageThreshold: Int

    public init(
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
        self.atelierName = atelierName
        self.defaultWastePercentage = defaultWastePercentage
        self.defaultPaymentFeePercentage = defaultPaymentFeePercentage
        self.defaultTargetMarginPercentage = defaultTargetMarginPercentage
        self.creativeBudgetMode = creativeBudgetMode
        self.creativeBudgetValue = creativeBudgetValue
        self.stagnantWarningDays = stagnantWarningDays
        self.stagnantCriticalDays = stagnantCriticalDays
        self.championUsageThreshold = championUsageThreshold
    }
}

// MARK: - @MainActor Snapshot Converters

@MainActor
public extension Ingredient {
    func snapshot() -> IngredientSnapshot {
        IngredientSnapshot(
            id: id,
            name: name,
            category: category,
            unit: unit,
            stockQuantity: stockQuantity,
            minimumStock: minimumStock,
            averageUnitCost: averageUnitCost,
            supplierName: supplierName,
            isNoveltyPurchase: isNoveltyPurchase,
            createdAt: createdAt,
            lastPurchasedAt: lastPurchasedAt,
            lastUsedAt: lastUsedAt,
            usageCount: usageCount,
            totalUsedUnits: totalUsedUnits
        )
    }
}

@MainActor
public extension ProductFormula {
    func snapshot() -> FormulaSnapshot {
        FormulaSnapshot(
            id: id,
            name: name,
            productType: productType,
            volumeLabel: volumeLabel,
            wastePercentage: wastePercentage,
            targetMarginPercentage: targetMarginPercentage,
            wholesaleDiscountPercentage: wholesaleDiscountPercentage,
            items: items.map {
                FormulaItemSnapshot(
                    id: $0.id,
                    ingredientId: $0.ingredientId,
                    ingredientName: $0.ingredientName,
                    slotRole: $0.slotRole,
                    quantity: $0.quantity
                )
            }
        )
    }
}

@MainActor
public extension ReadyStockItem {
    func snapshot() -> ReadyStockSnapshot {
        ReadyStockSnapshot(
            id: id,
            productName: productName,
            customizationSummary: customizationSummary,
            productType: productType,
            formulaId: formulaId,
            collectionId: collectionId,
            quantityAvailable: quantityAvailable,
            unitCost: unitCost,
            regularSalePrice: regularSalePrice,
            producedAt: producedAt
        )
    }
}

@MainActor
public extension ProductCollection {
    func snapshot() -> CollectionSnapshot {
        CollectionSnapshot(
            id: id,
            name: name,
            subtitle: subtitle,
            plannedUnits: plannedUnits,
            extraInvestmentCost: extraInvestmentCost,
            targetUnitPrice: targetUnitPrice,
            accentHex: accentHex,
            symbolName: symbolName,
            isArchived: isArchived,
            createdAt: createdAt
        )
    }
}

@MainActor
public extension OrderRecord {
    func snapshot() -> OrderSnapshot {
        OrderSnapshot(
            id: id,
            customerName: customerName,
            productName: productName,
            customizationSummary: customizationSummary,
            formulaId: formulaId,
            readyStockItemId: readyStockItemId,
            collectionId: collectionId,
            quantity: quantity,
            unitCost: unitCost,
            unitSalePrice: unitSalePrice,
            discountAmount: discountAmount,
            paymentFeePercentage: paymentFeePercentage,
            channel: channel,
            kind: kind,
            status: status,
            orderedAt: orderedAt,
            deliveredAt: deliveredAt
        )
    }
}

@MainActor
public extension PurchaseRecord {
    func snapshot() -> PurchaseSnapshot {
        PurchaseSnapshot(
            id: id,
            ingredientId: ingredientId,
            ingredientName: ingredientName,
            category: category,
            totalCost: totalCost,
            purchasedAt: purchasedAt,
            isNoveltySpend: isNoveltySpend,
            collectionId: collectionId
        )
    }
}

@MainActor
public extension ExpenseRecord {
    func snapshot() -> ExpenseSnapshot {
        ExpenseSnapshot(
            id: id,
            title: title,
            category: category,
            amount: amount,
            date: date
        )
    }
}

@MainActor
public extension SampleUsageRecord {
    func snapshot() -> SampleUsageSnapshot {
        SampleUsageSnapshot(
            id: id,
            ingredientId: ingredientId,
            ingredientName: ingredientName,
            unit: unit,
            quantityUsed: quantityUsed,
            estimatedCost: estimatedCost,
            reason: reason,
            date: date,
            notes: notes
        )
    }
}

@MainActor
public extension AtelierSettings {
    func snapshot() -> SettingsSnapshot {
        SettingsSnapshot(
            atelierName: atelierName,
            defaultWastePercentage: defaultWastePercentage,
            defaultPaymentFeePercentage: defaultPaymentFeePercentage,
            defaultTargetMarginPercentage: defaultTargetMarginPercentage,
            creativeBudgetMode: creativeBudgetMode,
            creativeBudgetValue: creativeBudgetValue,
            stagnantWarningDays: stagnantWarningDays,
            stagnantCriticalDays: stagnantCriticalDays,
            championUsageThreshold: championUsageThreshold
        )
    }
}
