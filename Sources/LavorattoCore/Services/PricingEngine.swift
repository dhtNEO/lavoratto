import Foundation

public struct FormulaCostBreakdown: Sendable, Equatable {
    public let rawSubtotal: Double
    public let wasteCost: Double
    public let totalUnitCost: Double

    public init(rawSubtotal: Double, wasteCost: Double, totalUnitCost: Double) {
        self.rawSubtotal = rawSubtotal
        self.wasteCost = wasteCost
        self.totalUnitCost = totalUnitCost
    }
}

public struct PricingBreakdown: Sendable, Equatable {
    public let unitCost: Double
    public let suggestedRetailPrice: Double
    public let suggestedWholesalePrice: Double
    public let effectiveSalePrice: Double
    public let paymentFeeAmount: Double
    public let netProfit: Double
    public let netMarginPercentage: Double
    public let markupMultiplier: Double
    public let isBelowCost: Bool

    public init(
        unitCost: Double,
        suggestedRetailPrice: Double,
        suggestedWholesalePrice: Double,
        effectiveSalePrice: Double,
        paymentFeeAmount: Double,
        netProfit: Double,
        netMarginPercentage: Double,
        markupMultiplier: Double,
        isBelowCost: Bool
    ) {
        self.unitCost = unitCost
        self.suggestedRetailPrice = suggestedRetailPrice
        self.suggestedWholesalePrice = suggestedWholesalePrice
        self.effectiveSalePrice = effectiveSalePrice
        self.paymentFeeAmount = paymentFeeAmount
        self.netProfit = netProfit
        self.netMarginPercentage = netMarginPercentage
        self.markupMultiplier = markupMultiplier
        self.isBelowCost = isBelowCost
    }
}

public struct ClearancePricing: Sendable, Equatable {
    public let unitCost: Double
    public let minimumBreakEvenPrice: Double
    public let suggestedQuickSalePrice: Double
    public let suggestedComboTwoPrice: Double

    public init(
        unitCost: Double,
        minimumBreakEvenPrice: Double,
        suggestedQuickSalePrice: Double,
        suggestedComboTwoPrice: Double
    ) {
        self.unitCost = unitCost
        self.minimumBreakEvenPrice = minimumBreakEvenPrice
        self.suggestedQuickSalePrice = suggestedQuickSalePrice
        self.suggestedComboTwoPrice = suggestedComboTwoPrice
    }
}

public enum PricingEngine: Sendable {
    public static func weightedAverageCost(
        currentStock: Double,
        currentAvgCost: Double,
        addedQuantity: Double,
        purchaseTotalCost: Double
    ) -> Double {
        let safeStock = max(0, currentStock)
        let safeAdded = max(0, addedQuantity)
        let totalQty = safeStock + safeAdded
        guard totalQty > 0 else { return max(0, currentAvgCost) }
        let existingValue = safeStock * max(0, currentAvgCost)
        let newValue = max(0, purchaseTotalCost)
        return (existingValue + newValue) / totalQty
    }

    public static func calculateFormulaCost(
        items: [(unitCost: Double, quantity: Double)],
        wastePercentage: Double
    ) -> FormulaCostBreakdown {
        let raw = items.reduce(0.0) { partial, item in
            partial + (max(0, item.unitCost) * max(0, item.quantity))
        }
        let wasteRate = max(0, wastePercentage) / 100.0
        let waste = raw * wasteRate
        return FormulaCostBreakdown(
            rawSubtotal: raw,
            wasteCost: waste,
            totalUnitCost: raw + waste
        )
    }

    public static func calculatePricing(
        unitCost: Double,
        targetMarginPercentage: Double,
        paymentFeePercentage: Double,
        wholesaleDiscountPercentage: Double = 25.0,
        customSalePrice: Double? = nil
    ) -> PricingBreakdown {
        let cost = max(0, unitCost)
        let feeRate = max(0, min(50, paymentFeePercentage)) / 100.0
        let marginRate = max(0, min(85, targetMarginPercentage)) / 100.0
        let denominator = max(0.08, 1.0 - marginRate - feeRate)

        let rawRetail = cost / denominator
        let suggestedRetail = roundNicely(rawRetail)
        let wholesaleFactor = max(0.3, 1.0 - max(0, min(60, wholesaleDiscountPercentage)) / 100.0)
        let suggestedWholesale = max(cost / max(0.2, 1.0 - feeRate), roundNicely(suggestedRetail * wholesaleFactor))

        let effectivePrice = max(0, customSalePrice ?? suggestedRetail)
        let feeAmount = effectivePrice * feeRate
        let netProfit = effectivePrice - feeAmount - cost
        let netMarginPct = effectivePrice > 0 ? (netProfit / effectivePrice) * 100.0 : 0
        let markup = cost > 0 ? effectivePrice / cost : 0

        return PricingBreakdown(
            unitCost: cost,
            suggestedRetailPrice: suggestedRetail,
            suggestedWholesalePrice: suggestedWholesale,
            effectiveSalePrice: effectivePrice,
            paymentFeeAmount: feeAmount,
            netProfit: netProfit,
            netMarginPercentage: netMarginPct,
            markupMultiplier: markup,
            isBelowCost: netProfit < 0
        )
    }

    public static func clearancePricing(
        unitCost: Double,
        paymentFeePercentage: Double,
        desiredRecoveryBufferPercentage: Double = 15.0
    ) -> ClearancePricing {
        let cost = max(0, unitCost)
        let feeRate = max(0, min(40, paymentFeePercentage)) / 100.0
        let breakEven = cost / max(0.2, 1.0 - feeRate)
        let quickSale = roundNicely(breakEven * (1.0 + max(0, desiredRecoveryBufferPercentage) / 100.0))
        let comboTwo = roundNicely(quickSale * 1.85)
        return ClearancePricing(
            unitCost: cost,
            minimumBreakEvenPrice: ceil(breakEven * 100.0) / 100.0,
            suggestedQuickSalePrice: quickSale,
            suggestedComboTwoPrice: comboTwo
        )
    }

    private static func roundNicely(_ value: Double) -> Double {
        guard value > 0 else { return 0 }
        if value < 25 {
            return (value * 2).rounded() / 2.0
        }
        return value.rounded()
    }
}
