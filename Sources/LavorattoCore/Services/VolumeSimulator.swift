import Foundation

public enum VolumeVerdict: String, Sendable {
    case worthIt
    case cautionSlowTurnover
    case notWorthIt

    public var title: String {
        switch self {
        case .worthIt: return "Compensa comprar maior!"
        case .cautionSlowTurnover: return "Cuidado: retorno lento"
        case .notWorthIt: return "Não compensa comprar em volume"
        }
    }
}

public struct VolumeSimulationResult: Sendable, Equatable {
    public let smallUnitCost: Double
    public let bulkUnitCost: Double
    public let savingsPerBaseUnit: Double
    public let savingsPerProduct: Double
    public let savingsPercentage: Double
    public let extraUpfrontCash: Double
    public let productsToRecoverExtraCash: Int
    public let monthsOfStockAtCurrentPace: Double
    public let verdict: VolumeVerdict
    public let explanation: String

    public init(
        smallUnitCost: Double,
        bulkUnitCost: Double,
        savingsPerBaseUnit: Double,
        savingsPerProduct: Double,
        savingsPercentage: Double,
        extraUpfrontCash: Double,
        productsToRecoverExtraCash: Int,
        monthsOfStockAtCurrentPace: Double,
        verdict: VolumeVerdict,
        explanation: String
    ) {
        self.smallUnitCost = smallUnitCost
        self.bulkUnitCost = bulkUnitCost
        self.savingsPerBaseUnit = savingsPerBaseUnit
        self.savingsPerProduct = savingsPerProduct
        self.savingsPercentage = savingsPercentage
        self.extraUpfrontCash = extraUpfrontCash
        self.productsToRecoverExtraCash = productsToRecoverExtraCash
        self.monthsOfStockAtCurrentPace = monthsOfStockAtCurrentPace
        self.verdict = verdict
        self.explanation = explanation
    }
}

public enum VolumeSimulator: Sendable {
    public static func simulate(
        smallQty: Double,
        smallTotalPrice: Double,
        bulkQty: Double,
        bulkTotalPrice: Double,
        usagePerProduct: Double,
        estimatedMonthlyProducts: Double
    ) -> VolumeSimulationResult {
        let safeSmallQty = max(0.0001, smallQty)
        let safeBulkQty = max(0.0001, bulkQty)
        let safeUsage = max(0.0001, usagePerProduct)
        let safeMonthlyProducts = max(0.1, estimatedMonthlyProducts)

        let smallUnit = max(0, smallTotalPrice) / safeSmallQty
        let bulkUnit = max(0, bulkTotalPrice) / safeBulkQty
        let savingsPerUnit = smallUnit - bulkUnit
        let savingsPerProduct = savingsPerUnit * safeUsage
        let savingsPct = smallUnit > 0 ? (savingsPerUnit / smallUnit) * 100.0 : 0
        let extraCash = max(0, bulkTotalPrice - smallTotalPrice)

        let unitsFromBulk = safeBulkQty / safeUsage
        let monthsOfStock = unitsFromBulk / safeMonthlyProducts

        let productsToRecover: Int
        if savingsPerProduct > 0.001 && extraCash > 0 {
            let raw = extraCash / savingsPerProduct
            productsToRecover = (raw.isFinite && raw > 0) ? Int(min(Double(Int.max / 2), ceil(raw))) : 0
        } else {
            productsToRecover = 0
        }

        let verdict: VolumeVerdict
        let explanation: String

        if savingsPerUnit <= 0 || bulkUnit >= smallUnit {
            verdict = .notWorthIt
            explanation = "O preço por unidade no pacote maior não ficou mais barato do que comprar pequeno."
        } else if monthsOfStock <= 4.5 {
            verdict = .worthIt
            explanation = "Você economiza \(String(format: "%.0f", savingsPct))% por item, paga a diferença vendendo \(productsToRecover) produtos e consome o lote em ~\(String(format: "%.1f", monthsOfStock)) meses."
        } else if monthsOfStock <= 9.0 {
            verdict = .cautionSlowTurnover
            explanation = "O desconto é bom (\(String(format: "%.0f", savingsPct))%), mas no seu ritmo atual esse estoque dura ~\(String(format: "%.1f", monthsOfStock)) meses. Só compre se for um aroma/frasco campeão."
        } else {
            verdict = .notWorthIt
            explanation = "Esse volume ficaria parado por ~\(String(format: "%.0f", monthsOfStock)) meses na prateleira. Prefira comprar em menor quantidade para não empatar seu caixa."
        }

        return VolumeSimulationResult(
            smallUnitCost: smallUnit,
            bulkUnitCost: bulkUnit,
            savingsPerBaseUnit: savingsPerUnit,
            savingsPerProduct: savingsPerProduct,
            savingsPercentage: savingsPct,
            extraUpfrontCash: extraCash,
            productsToRecoverExtraCash: productsToRecover,
            monthsOfStockAtCurrentPace: monthsOfStock,
            verdict: verdict,
            explanation: explanation
        )
    }

    public static func classifyChampionsAndOrnaments(
        ingredients: [IngredientSnapshot],
        now: Date = Date(),
        warningDays: Int = 30,
        criticalDays: Int = 60,
        championUsageThreshold: Int = 5
    ) -> (champions: [IngredientSnapshot], ornaments: [IngredientSnapshot]) {
        var champions: [IngredientSnapshot] = []
        var ornaments: [IngredientSnapshot] = []

        for item in ingredients {
            let status = ShelfAdvisor.shelfStatus(
                for: item,
                now: now,
                warningDays: warningDays,
                criticalDays: criticalDays,
                championUsageThreshold: championUsageThreshold
            )
            if status == .champion || (item.usageCount >= max(3, championUsageThreshold - 1) && !status.isStagnant) {
                champions.append(item)
            } else if status.isStagnant || status == .unusedNew || item.usageCount <= 2 {
                ornaments.append(item)
            }
        }

        champions.sort { $0.usageCount > $1.usageCount }
        ornaments.sort { $0.stockValue > $1.stockValue }
        return (champions, ornaments)
    }
}
