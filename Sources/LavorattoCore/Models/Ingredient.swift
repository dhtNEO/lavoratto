import Foundation
import SwiftData

@Model
public final class Ingredient {
    public var id: UUID
    public var name: String
    public var categoryRaw: String
    public var unitRaw: String
    public var stockQuantity: Double
    public var minimumStock: Double
    public var averageUnitCost: Double
    public var supplierName: String
    public var isNoveltyPurchase: Bool
    public var createdAt: Date
    public var lastPurchasedAt: Date?
    public var lastUsedAt: Date?
    public var usageCount: Int
    public var totalUsedUnits: Double
    public var notes: String

    public init(
        id: UUID = UUID(),
        name: String,
        category: IngredientCategory,
        unit: MeasurementUnit,
        stockQuantity: Double = 0,
        minimumStock: Double = 0,
        averageUnitCost: Double = 0,
        supplierName: String = "",
        isNoveltyPurchase: Bool = false,
        createdAt: Date = Date(),
        lastPurchasedAt: Date? = nil,
        lastUsedAt: Date? = nil,
        usageCount: Int = 0,
        totalUsedUnits: Double = 0,
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.categoryRaw = category.rawValue
        self.unitRaw = unit.rawValue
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
        self.notes = notes
    }

    public var category: IngredientCategory {
        get { IngredientCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    public var unit: MeasurementUnit {
        get { MeasurementUnit(rawValue: unitRaw) ?? .unit }
        set { unitRaw = newValue.rawValue }
    }

    public var stockValue: Double {
        max(0, stockQuantity) * max(0, averageUnitCost)
    }
}

@Model
public final class PurchaseRecord {
    public var id: UUID
    public var ingredientId: UUID
    public var ingredientName: String
    public var categoryRaw: String
    public var packQuantity: Double
    public var packUnitRaw: String
    public var baseQuantityAdded: Double
    public var totalCost: Double
    public var unitCostInBase: Double
    public var supplierName: String
    public var purchasedAt: Date
    public var isNoveltySpend: Bool
    public var collectionId: UUID?
    public var notes: String

    public init(
        id: UUID = UUID(),
        ingredientId: UUID,
        ingredientName: String,
        category: IngredientCategory,
        packQuantity: Double,
        packUnit: PurchasePackUnit,
        baseQuantityAdded: Double,
        totalCost: Double,
        unitCostInBase: Double,
        supplierName: String = "",
        purchasedAt: Date = Date(),
        isNoveltySpend: Bool = false,
        collectionId: UUID? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.ingredientName = ingredientName
        self.categoryRaw = category.rawValue
        self.packQuantity = packQuantity
        self.packUnitRaw = packUnit.rawValue
        self.baseQuantityAdded = baseQuantityAdded
        self.totalCost = totalCost
        self.unitCostInBase = unitCostInBase
        self.supplierName = supplierName
        self.purchasedAt = purchasedAt
        self.isNoveltySpend = isNoveltySpend
        self.collectionId = collectionId
        self.notes = notes
    }

    public var category: IngredientCategory {
        get { IngredientCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    public var packUnit: PurchasePackUnit {
        get { PurchasePackUnit(rawValue: packUnitRaw) ?? .unit }
        set { packUnitRaw = newValue.rawValue }
    }
}
