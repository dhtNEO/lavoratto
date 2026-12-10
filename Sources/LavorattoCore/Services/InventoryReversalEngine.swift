import Foundation

public struct PurchaseReversalResult: Sendable, Equatable {
    public let newStock: Double
    public let newAverageUnitCost: Double

    public init(newStock: Double, newAverageUnitCost: Double) {
        self.newStock = newStock
        self.newAverageUnitCost = newAverageUnitCost
    }
}

public enum InventoryReversalEngine: Sendable {
    public static func reversePurchase(
        currentStock: Double,
        currentAvgCost: Double,
        removedBaseQuantity: Double,
        removedTotalCost: Double
    ) -> PurchaseReversalResult {
        let safeCurrentStock = max(0, currentStock)
        let safeAvg = max(0, currentAvgCost)
        let safeRemovedQty = max(0, removedBaseQuantity)
        let safeRemovedCost = max(0, removedTotalCost)

        let remainingStock = max(0, safeCurrentStock - safeRemovedQty)
        guard remainingStock > 0.0001 else {
            // Preserve last known unit cost so existing formulas don't collapse to R$ 0
            return PurchaseReversalResult(newStock: 0, newAverageUnitCost: safeAvg)
        }

        let currentValue = safeCurrentStock * safeAvg
        let remainingValue = currentValue - safeRemovedCost
        let newAvg = remainingValue > 0 ? (remainingValue / remainingStock) : safeAvg

        return PurchaseReversalResult(
            newStock: remainingStock,
            newAverageUnitCost: newAvg
        )
    }

    public static func adjustPurchase(
        currentStock: Double,
        currentAvgCost: Double,
        oldBaseQuantity: Double,
        oldTotalCost: Double,
        newBaseQuantity: Double,
        newTotalCost: Double
    ) -> PurchaseReversalResult {
        let reversed = reversePurchase(
            currentStock: currentStock,
            currentAvgCost: currentAvgCost,
            removedBaseQuantity: oldBaseQuantity,
            removedTotalCost: oldTotalCost
        )
        let safeNewQty = max(0, newBaseQuantity)
        let updatedAvg = PricingEngine.weightedAverageCost(
            currentStock: reversed.newStock,
            currentAvgCost: reversed.newAverageUnitCost,
            addedQuantity: safeNewQty,
            purchaseTotalCost: newTotalCost
        )
        return PurchaseReversalResult(
            newStock: reversed.newStock + safeNewQty,
            newAverageUnitCost: updatedAvg
        )
    }

    /// Positive delta = additional units to deduct; negative delta = units to restore.
    public static func orderStockDelta(
        oldQuantity: Int,
        oldDeducted: Bool,
        newQuantity: Int,
        newShouldDeduct: Bool
    ) -> Int {
        let safeOld = max(0, oldQuantity)
        let safeNew = max(0, newQuantity)

        switch (oldDeducted, newShouldDeduct) {
        case (false, true):
            return safeNew
        case (true, false):
            return -safeOld
        case (true, true):
            return safeNew - safeOld
        case (false, false):
            return 0
        }
    }
}
