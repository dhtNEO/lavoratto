import Foundation
import SwiftData

@Model
public final class ReadyStockItem {
    public var id: UUID
    public var productName: String
    public var customizationSummary: String
    public var productTypeRaw: String
    public var formulaId: UUID?
    public var collectionId: UUID?
    public var quantityAvailable: Int
    public var unitCost: Double
    public var regularSalePrice: Double
    public var producedAt: Date
    public var notes: String

    public init(
        id: UUID = UUID(),
        productName: String,
        customizationSummary: String = "",
        productType: ProductType = .homeSpray,
        formulaId: UUID? = nil,
        collectionId: UUID? = nil,
        quantityAvailable: Int,
        unitCost: Double,
        regularSalePrice: Double,
        producedAt: Date = Date(),
        notes: String = ""
    ) {
        self.id = id
        self.productName = productName
        self.customizationSummary = customizationSummary
        self.productTypeRaw = productType.rawValue
        self.formulaId = formulaId
        self.collectionId = collectionId
        self.quantityAvailable = quantityAvailable
        self.unitCost = unitCost
        self.regularSalePrice = regularSalePrice
        self.producedAt = producedAt
        self.notes = notes
    }

    public var productType: ProductType {
        get { ProductType(rawValue: productTypeRaw) ?? .other }
        set { productTypeRaw = newValue.rawValue }
    }

    public var totalIdleCost: Double {
        Double(max(0, quantityAvailable)) * max(0, unitCost)
    }
}

@Model
public final class OrderRecord {
    public var id: UUID
    public var customerName: String
    public var productName: String
    public var customizationSummary: String
    public var formulaId: UUID?
    public var readyStockItemId: UUID?
    public var collectionId: UUID?
    public var quantity: Int
    public var unitCost: Double
    public var unitSalePrice: Double
    public var discountAmount: Double
    public var paymentFeePercentage: Double
    public var channelRaw: String
    public var kindRaw: String
    public var statusRaw: String
    public var orderedAt: Date
    public var deliveredAt: Date?
    public var inventoryDeducted: Bool
    public var usedIngredientSummaryJSON: String
    public var notes: String

    public init(
        id: UUID = UUID(),
        customerName: String = "Cliente do Ateliê",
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
        status: OrderStatus = .inProduction,
        orderedAt: Date = Date(),
        deliveredAt: Date? = nil,
        inventoryDeducted: Bool = false,
        usedIngredientSummaryJSON: String = "[]",
        notes: String = ""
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
        self.channelRaw = channel.rawValue
        self.kindRaw = kind.rawValue
        self.statusRaw = status.rawValue
        self.orderedAt = orderedAt
        self.deliveredAt = deliveredAt
        self.inventoryDeducted = inventoryDeducted
        self.usedIngredientSummaryJSON = usedIngredientSummaryJSON
        self.notes = notes
    }

    public var channel: SalesChannel {
        get { SalesChannel(rawValue: channelRaw) ?? .whatsapp }
        set { channelRaw = newValue.rawValue }
    }

    public var kind: OrderKind {
        get { OrderKind(rawValue: kindRaw) ?? .madeToOrder }
        set { kindRaw = newValue.rawValue }
    }

    public var status: OrderStatus {
        get { OrderStatus(rawValue: statusRaw) ?? .inProduction }
        set { statusRaw = newValue.rawValue }
    }
}

@Model
public final class ExpenseRecord {
    public var id: UUID
    public var title: String
    public var categoryRaw: String
    public var amount: Double
    public var date: Date
    public var isRecurring: Bool
    public var notes: String

    public init(
        id: UUID = UUID(),
        title: String,
        category: ExpenseCategory = .fixedOverhead,
        amount: Double,
        date: Date = Date(),
        isRecurring: Bool = false,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.categoryRaw = category.rawValue
        self.amount = amount
        self.date = date
        self.isRecurring = isRecurring
        self.notes = notes
    }

    public var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }
}

@Model
public final class SampleUsageRecord {
    public var id: UUID
    public var ingredientId: UUID
    public var ingredientName: String
    public var unitRaw: String
    public var quantityUsed: Double
    public var estimatedCost: Double
    public var reasonRaw: String
    public var date: Date
    public var notes: String

    public init(
        id: UUID = UUID(),
        ingredientId: UUID,
        ingredientName: String,
        unit: MeasurementUnit,
        quantityUsed: Double,
        estimatedCost: Double,
        reason: SampleUsageReason = .formulaTest,
        date: Date = Date(),
        notes: String = ""
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.ingredientName = ingredientName
        self.unitRaw = unit.rawValue
        self.quantityUsed = quantityUsed
        self.estimatedCost = estimatedCost
        self.reasonRaw = reason.rawValue
        self.date = date
        self.notes = notes
    }

    public var unit: MeasurementUnit {
        get { MeasurementUnit(rawValue: unitRaw) ?? .unit }
        set { unitRaw = newValue.rawValue }
    }

    public var reason: SampleUsageReason {
        get { SampleUsageReason(rawValue: reasonRaw) ?? .formulaTest }
        set { reasonRaw = newValue.rawValue }
    }
}
