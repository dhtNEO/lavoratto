import Foundation
import SwiftData

@Model
public final class ProductFormula {
    public var id: UUID
    public var name: String
    public var productTypeRaw: String
    public var volumeLabel: String
    public var wastePercentage: Double
    public var targetMarginPercentage: Double
    public var wholesaleDiscountPercentage: Double
    public var notes: String
    @Attribute(.externalStorage) public var imageData: Data?
    public var createdAt: Date
    public var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \FormulaItem.formula)
    public var items: [FormulaItem]

    public init(
        id: UUID = UUID(),
        name: String,
        productType: ProductType,
        volumeLabel: String = "",
        wastePercentage: Double = 4.0,
        targetMarginPercentage: Double = 55.0,
        wholesaleDiscountPercentage: Double = 25.0,
        notes: String = "",
        imageData: Data? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        items: [FormulaItem] = []
    ) {
        self.id = id
        self.name = name
        self.productTypeRaw = productType.rawValue
        self.volumeLabel = volumeLabel
        self.wastePercentage = wastePercentage
        self.targetMarginPercentage = targetMarginPercentage
        self.wholesaleDiscountPercentage = wholesaleDiscountPercentage
        self.notes = notes
        self.imageData = imageData
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.items = items
    }

    public var productType: ProductType {
        get { ProductType(rawValue: productTypeRaw) ?? .other }
        set { productTypeRaw = newValue.rawValue }
    }
}

@Model
public final class FormulaItem {
    public var id: UUID
    public var ingredientId: UUID
    public var ingredientName: String
    public var slotRoleRaw: String
    public var quantity: Double
    public var formula: ProductFormula?

    public init(
        id: UUID = UUID(),
        ingredientId: UUID,
        ingredientName: String,
        slotRole: FormulaSlotRole,
        quantity: Double,
        formula: ProductFormula? = nil
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.ingredientName = ingredientName
        self.slotRoleRaw = slotRole.rawValue
        self.quantity = quantity
        self.formula = formula
    }

    public var slotRole: FormulaSlotRole {
        get { FormulaSlotRole(rawValue: slotRoleRaw) ?? .baseFormula }
        set { slotRoleRaw = newValue.rawValue }
    }
}
