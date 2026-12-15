import Foundation

public struct ShelfSummary: Sendable, Equatable {
    public let totalIngredientValue: Double
    public let stagnantIngredientValue: Double
    public let stagnantIngredientCount: Int
    public let lowStockCount: Int
    public let championCount: Int
    public let readyStockIdleValue: Double
    public let readyStockUnitsCount: Int
    public let stagnantReadyStockValue: Double

    public var totalMoneyOnShelf: Double {
        totalIngredientValue + readyStockIdleValue
    }

    public var totalStagnantMoney: Double {
        stagnantIngredientValue + stagnantReadyStockValue
    }
}

public struct CraftIdea: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let formulaId: UUID
    public let formulaName: String
    public let productType: ProductType
    public let essenceName: String
    public let essenceIngredientId: UUID?
    public let maxBuildableUnits: Int
    public let unitCost: Double
    public let suggestedUnitPrice: Double
    public let rescuedIngredientNames: [String]
    public let rescuedStockValue: Double
    public let potentialRevenue: Double
    public let potentialProfit: Double
    public let friendlyPitch: String

    public init(
        id: UUID = UUID(),
        formulaId: UUID,
        formulaName: String,
        productType: ProductType,
        essenceName: String,
        essenceIngredientId: UUID?,
        maxBuildableUnits: Int,
        unitCost: Double,
        suggestedUnitPrice: Double,
        rescuedIngredientNames: [String],
        rescuedStockValue: Double,
        potentialRevenue: Double,
        potentialProfit: Double,
        friendlyPitch: String
    ) {
        self.id = id
        self.formulaId = formulaId
        self.formulaName = formulaName
        self.productType = productType
        self.essenceName = essenceName
        self.essenceIngredientId = essenceIngredientId
        self.maxBuildableUnits = maxBuildableUnits
        self.unitCost = unitCost
        self.suggestedUnitPrice = suggestedUnitPrice
        self.rescuedIngredientNames = rescuedIngredientNames
        self.rescuedStockValue = rescuedStockValue
        self.potentialRevenue = potentialRevenue
        self.potentialProfit = potentialProfit
        self.friendlyPitch = friendlyPitch
    }
}

public struct PurchaseNudge: Sendable, Equatable {
    public let category: IngredientCategory
    public let stagnantCountInCategory: Int
    public let stagnantValueInCategory: Double
    public let title: String
    public let message: String
    public let isOverCreativeBudget: Bool

    public init(
        category: IngredientCategory,
        stagnantCountInCategory: Int,
        stagnantValueInCategory: Double,
        title: String,
        message: String,
        isOverCreativeBudget: Bool
    ) {
        self.category = category
        self.stagnantCountInCategory = stagnantCountInCategory
        self.stagnantValueInCategory = stagnantValueInCategory
        self.title = title
        self.message = message
        self.isOverCreativeBudget = isOverCreativeBudget
    }
}

public enum ShelfAdvisor: Sendable {
    public static func shelfStatus(
        for ingredient: IngredientSnapshot,
        now: Date = Date(),
        warningDays: Int = 30,
        criticalDays: Int = 60,
        championUsageThreshold: Int = 5
    ) -> ShelfStatus {
        if ingredient.minimumStock > 0 && ingredient.stockQuantity <= ingredient.minimumStock {
            return .lowStock
        }
        let idleDays = ingredient.daysSinceLastActivity(now: now)
        if ingredient.stockQuantity > 0 {
            if idleDays >= criticalDays {
                return .stagnant60
            }
            if idleDays >= warningDays {
                return .stagnant30
            }
        }
        if ingredient.usageCount >= championUsageThreshold {
            return .champion
        }
        if ingredient.isNoveltyPurchase && ingredient.usageCount <= 1 && idleDays < warningDays {
            return .unusedNew
        }
        return .active
    }

    public static func shelfSummary(
        ingredients: [IngredientSnapshot],
        readyStock: [ReadyStockSnapshot],
        now: Date = Date(),
        warningDays: Int = 30,
        criticalDays: Int = 60,
        championUsageThreshold: Int = 5
    ) -> ShelfSummary {
        var totalIngredientValue = 0.0
        var stagnantIngredientValue = 0.0
        var stagnantCount = 0
        var lowStockCount = 0
        var championCount = 0

        for item in ingredients {
            totalIngredientValue += item.stockValue
            let status = shelfStatus(
                for: item,
                now: now,
                warningDays: warningDays,
                criticalDays: criticalDays,
                championUsageThreshold: championUsageThreshold
            )
            if status.isStagnant {
                stagnantCount += 1
                stagnantIngredientValue += item.stockValue
            }
            if status == .lowStock {
                lowStockCount += 1
            }
            if status == .champion {
                championCount += 1
            }
        }

        let readyUnits = readyStock.reduce(0) { $0 + max(0, $1.quantityAvailable) }
        let readyValue = readyStock.reduce(0.0) { $0 + $1.totalIdleCost }
        let stagnantReadyValue = readyStock
            .filter { $0.quantityAvailable > 0 && $0.ageDays(now: now) >= warningDays }
            .reduce(0.0) { $0 + $1.totalIdleCost }

        return ShelfSummary(
            totalIngredientValue: totalIngredientValue,
            stagnantIngredientValue: stagnantIngredientValue,
            stagnantIngredientCount: stagnantCount,
            lowStockCount: lowStockCount,
            championCount: championCount,
            readyStockIdleValue: readyValue,
            readyStockUnitsCount: readyUnits,
            stagnantReadyStockValue: stagnantReadyValue
        )
    }

    public static func generateCraftIdeas(
        formulas: [FormulaSnapshot],
        ingredients: [IngredientSnapshot],
        paymentFeePercentage: Double = 4.0,
        now: Date = Date(),
        warningDays: Int = 30,
        criticalDays: Int = 60,
        championUsageThreshold: Int = 5
    ) -> [CraftIdea] {
        let byId = Dictionary(ingredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let essences = ingredients.filter { $0.category == .essence && $0.stockQuantity > 0 }
        var ideas: [CraftIdea] = []
        var seenSignatures = Set<String>()

        for formula in formulas where !formula.items.isEmpty {
            let essenceSlot = formula.items.first { $0.slotRole == .essence }
            var candidateEssences: [IngredientSnapshot?] = []

            if let essenceSlot, let defaultEssence = byId[essenceSlot.ingredientId] {
                candidateEssences.append(defaultEssence)
                // Also try substituting stagnant essences so the owner can rescue forgotten aromas
                for alt in essences where alt.id != defaultEssence.id {
                    let status = shelfStatus(
                        for: alt,
                        now: now,
                        warningDays: warningDays,
                        criticalDays: criticalDays,
                        championUsageThreshold: championUsageThreshold
                    )
                    if status.isStagnant || status == .unusedNew {
                        candidateEssences.append(alt)
                    }
                }
            } else {
                candidateEssences.append(nil)
            }

            for candidateEssence in candidateEssences {
                var effectiveItems: [(ingredient: IngredientSnapshot, quantity: Double)] = []
                var missingIngredient = false

                for item in formula.items {
                    let chosenIngredient: IngredientSnapshot?
                    if item.slotRole == .essence, let candidateEssence {
                        chosenIngredient = candidateEssence
                    } else {
                        chosenIngredient = byId[item.ingredientId]
                    }

                    guard let ingredient = chosenIngredient, item.quantity > 0 else {
                        missingIngredient = true
                        break
                    }
                    effectiveItems.append((ingredient, item.quantity))
                }

                if missingIngredient || effectiveItems.isEmpty { continue }

                let maxUnits = effectiveItems.map { pair in
                    let raw = pair.ingredient.stockQuantity / pair.quantity
                    guard raw.isFinite && raw > 0 else { return 0 }
                    return Int(min(Double(Int.max / 2), floor(raw)))
                }.min() ?? 0

                guard maxUnits >= 1 else { continue }

                var rescuedNames: [String] = []
                var rescuedValue = 0.0
                var costPairs: [(Double, Double)] = []

                for pair in effectiveItems {
                    costPairs.append((pair.ingredient.averageUnitCost, pair.quantity))
                    let st = shelfStatus(
                        for: pair.ingredient,
                        now: now,
                        warningDays: warningDays,
                        criticalDays: criticalDays,
                        championUsageThreshold: championUsageThreshold
                    )
                    if st.isStagnant || st == .unusedNew {
                        rescuedNames.append(pair.ingredient.name)
                        rescuedValue += pair.ingredient.averageUnitCost * pair.quantity * Double(maxUnits)
                    }
                }

                let cost = PricingEngine.calculateFormulaCost(
                    items: costPairs,
                    wastePercentage: formula.wastePercentage
                )
                let pricing = PricingEngine.calculatePricing(
                    unitCost: cost.totalUnitCost,
                    targetMarginPercentage: formula.targetMarginPercentage,
                    paymentFeePercentage: paymentFeePercentage,
                    wholesaleDiscountPercentage: formula.wholesaleDiscountPercentage
                )

                let essenceName = candidateEssence?.name ?? "Fórmula Original"
                let signature = "\(formula.id.uuidString)-\(candidateEssence?.id.uuidString ?? "orig")"
                guard !seenSignatures.contains(signature) else { continue }
                seenSignatures.insert(signature)

                let suggestedQty = min(maxUnits, 6)
                let revenue = Double(suggestedQty) * pricing.suggestedRetailPrice
                let profit = Double(suggestedQty) * pricing.netProfit

                let pitch: String
                if !rescuedNames.isEmpty {
                    let joined = rescuedNames.prefix(2).joined(separator: " + ")
                    pitch = "Você já tem \(joined) na prateleira. Dá para montar até \(maxUnits) un. sem comprar nada novo!"
                } else {
                    pitch = "Todos os insumos em estoque para montar até \(maxUnits) un. imediatas."
                }

                ideas.append(
                    CraftIdea(
                        formulaId: formula.id,
                        formulaName: formula.name,
                        productType: formula.productType,
                        essenceName: essenceName,
                        essenceIngredientId: candidateEssence?.id,
                        maxBuildableUnits: maxUnits,
                        unitCost: cost.totalUnitCost,
                        suggestedUnitPrice: pricing.suggestedRetailPrice,
                        rescuedIngredientNames: rescuedNames,
                        rescuedStockValue: rescuedValue,
                        potentialRevenue: revenue,
                        potentialProfit: profit,
                        friendlyPitch: pitch
                    )
                )
            }
        }

        return ideas.sorted { lhs, rhs in
            if (lhs.rescuedIngredientNames.isEmpty) != (rhs.rescuedIngredientNames.isEmpty) {
                return !lhs.rescuedIngredientNames.isEmpty
            }
            if abs(lhs.rescuedStockValue - rhs.rescuedStockValue) > 0.01 {
                return lhs.rescuedStockValue > rhs.rescuedStockValue
            }
            return lhs.potentialRevenue > rhs.potentialRevenue
        }
    }

    public static func purchaseNudge(
        category: IngredientCategory,
        ingredients: [IngredientSnapshot],
        noveltySpendThisMonth: Double,
        creativeBudgetLimit: Double,
        isNoveltySpend: Bool,
        now: Date = Date(),
        warningDays: Int = 30
    ) -> PurchaseNudge? {
        let sameCategory = ingredients.filter { $0.category == category && $0.stockQuantity > 0 }
        let stagnant = sameCategory.filter {
            let st = shelfStatus(for: $0, now: now, warningDays: warningDays)
            return st.isStagnant || st == .unusedNew
        }
        let stagnantValue = stagnant.reduce(0.0) { $0 + $1.stockValue }
        let overBudget = isNoveltySpend && creativeBudgetLimit > 0 && noveltySpendThisMonth >= creativeBudgetLimit

        if stagnant.isEmpty && !overBudget {
            return nil
        }

        let title: String
        let message: String
        if overBudget && !stagnant.isEmpty {
            title = "Lembrete carinhoso antes de comprar"
            message = "Sua Verba Criativa do mês já foi usada e você ainda tem \(stagnant.count) itens parados em \(category.displayName). Que tal testar um lote pequeno ou criar com o que já está na prateleira?"
        } else if overBudget {
            title = "Verba Criativa do mês no limite"
            message = "Você já investiu R$ \(String(format: "%.2f", noveltySpendThisMonth).replacingOccurrences(of: ".", with: ",")) em novidades este mês. Se for para um pedido fechado, ótimo — se for teste, compre a menor quantidade possível."
        } else {
            title = "Olha o que já mora na sua prateleira"
            message = "Você já tem \(stagnant.count) item(ns) sem giro recente em \(category.displayName) (somando R$ \(String(format: "%.2f", stagnantValue).replacingOccurrences(of: ".", with: ","))). Se for novidade, comece pequenininho!"
        }

        return PurchaseNudge(
            category: category,
            stagnantCountInCategory: stagnant.count,
            stagnantValueInCategory: stagnantValue,
            title: title,
            message: message,
            isOverCreativeBudget: overBudget
        )
    }
}
