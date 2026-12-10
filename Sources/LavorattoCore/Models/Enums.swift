import Foundation

public enum IngredientCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case essence
    case baseLiquid
    case bottle
    case capValve
    case boxPackaging
    case labelRibbon
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .essence: return "Essências"
        case .baseLiquid: return "Bases & Álcool"
        case .bottle: return "Frascos"
        case .capValve: return "Válvulas & Varetas"
        case .boxPackaging: return "Caixas & Embalagens"
        case .labelRibbon: return "Rótulos & Fitas"
        case .other: return "Outros"
        }
    }

    public var symbolName: String {
        switch self {
        case .essence: return "drop.fill"
        case .baseLiquid: return "flask.fill"
        case .bottle: return "wineglass"
        case .capValve: return "sparkles"
        case .boxPackaging: return "gift.fill"
        case .labelRibbon: return "tag.fill"
        case .other: return "tray.fill"
        }
    }

    public var defaultMeasurementUnit: MeasurementUnit {
        switch self {
        case .essence, .baseLiquid: return .milliliter
        case .bottle, .capValve, .boxPackaging, .labelRibbon, .other: return .unit
        }
    }
}

public enum MeasurementUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case milliliter
    case gram
    case unit

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .milliliter: return "ml"
        case .gram: return "g"
        case .unit: return "un"
        }
    }

    public var displayName: String {
        switch self {
        case .milliliter: return "Mililitros (ml)"
        case .gram: return "Gramas (g)"
        case .unit: return "Unidades (un)"
        }
    }
}

public enum PurchasePackUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case milliliter
    case liter
    case gram
    case kilogram
    case unit
    case dozen
    case fiftyPack
    case hundredPack

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .milliliter: return "ml"
        case .liter: return "Litro (1.000 ml)"
        case .gram: return "g"
        case .kilogram: return "Quilo (1.000 g)"
        case .unit: return "Unidade (1 un)"
        case .dozen: return "Dúzia (12 un)"
        case .fiftyPack: return "Pacote c/ 50 un"
        case .hundredPack: return "Cento (100 un)"
        }
    }

    public var multiplierToBase: Double {
        switch self {
        case .milliliter, .gram, .unit: return 1
        case .liter, .kilogram: return 1000
        case .dozen: return 12
        case .fiftyPack: return 50
        case .hundredPack: return 100
        }
    }

    public var compatibleBaseUnit: MeasurementUnit {
        switch self {
        case .milliliter, .liter: return .milliliter
        case .gram, .kilogram: return .gram
        case .unit, .dozen, .fiftyPack, .hundredPack: return .unit
        }
    }

    public func toBaseQuantity(_ packQuantity: Double) -> Double {
        max(0, packQuantity) * multiplierToBase
    }

    public static func compatiblePackUnits(for baseUnit: MeasurementUnit) -> [PurchasePackUnit] {
        switch baseUnit {
        case .milliliter: return [.milliliter, .liter]
        case .gram: return [.gram, .kilogram]
        case .unit: return [.unit, .dozen, .fiftyPack, .hundredPack]
        }
    }

    public static func defaultPackUnit(for baseUnit: MeasurementUnit) -> PurchasePackUnit {
        switch baseUnit {
        case .milliliter: return .milliliter
        case .gram: return .gram
        case .unit: return .unit
        }
    }
}

public enum ProductType: String, Codable, CaseIterable, Identifiable, Sendable {
    case homeSpray
    case perfume
    case diffuser
    case candle
    case kit
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .homeSpray: return "Home Spray"
        case .perfume: return "Perfume / Eau de Parfum"
        case .diffuser: return "Difusor de Varetas"
        case .candle: return "Vela Aromática"
        case .kit: return "Kit Presente"
        case .other: return "Outro"
        }
    }

    public var symbolName: String {
        switch self {
        case .homeSpray: return "humidity.fill"
        case .perfume: return "sparkles"
        case .diffuser: return "leaf.fill"
        case .candle: return "flame.fill"
        case .kit: return "gift.fill"
        case .other: return "wand.and.stars"
        }
    }
}

public enum FormulaSlotRole: String, Codable, CaseIterable, Identifiable, Sendable {
    case baseFormula
    case essence
    case bottle
    case packaging
    case label

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .baseFormula: return "Base da Fórmula"
        case .essence: return "Essência"
        case .bottle: return "Frasco & Válvula"
        case .packaging: return "Caixa / Embalagem"
        case .label: return "Rótulo / Acabamento"
        }
    }

    public var isModularSwappable: Bool {
        self != .baseFormula
    }

    public var preferredCategories: [IngredientCategory] {
        switch self {
        case .baseFormula: return [.baseLiquid, .other, .capValve]
        case .essence: return [.essence]
        case .bottle: return [.bottle, .capValve]
        case .packaging: return [.boxPackaging, .other]
        case .label: return [.labelRibbon]
        }
    }
}

public enum SalesChannel: String, Codable, CaseIterable, Identifiable, Sendable {
    case whatsapp
    case instagram
    case inPerson
    case fair
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .whatsapp: return "WhatsApp"
        case .instagram: return "Instagram"
        case .inPerson: return "Presencial / Ateliê"
        case .fair: return "Feira / Evento"
        case .other: return "Outro Canal"
        }
    }
}

public enum OrderKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case madeToOrder
    case readyStock
    case clearance

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .madeToOrder: return "Sob Encomenda"
        case .readyStock: return "Pronta-Entrega"
        case .clearance: return "Desapego / Promo"
        }
    }
}

public enum OrderStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case quote
    case inProduction
    case delivered

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .quote: return "Orçamento"
        case .inProduction: return "Em Produção"
        case .delivered: return "Entregue / Pago"
        }
    }
}

public enum ExpenseCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case fixedOverhead
    case marketingDesign
    case shippingSupplies
    case taxesFees
    case equipment
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .fixedOverhead: return "Custos Fixos"
        case .marketingDesign: return "Design & Gráfica"
        case .shippingSupplies: return "Envio & Sacolas"
        case .taxesFees: return "MEI & Taxas"
        case .equipment: return "Utensílios"
        case .other: return "Outros"
        }
    }

    public var symbolName: String {
        switch self {
        case .fixedOverhead: return "house.fill"
        case .marketingDesign: return "paintbrush.pointed.fill"
        case .shippingSupplies: return "shippingbox.fill"
        case .taxesFees: return "doc.text.fill"
        case .equipment: return "eyedropper.halffull"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

public enum CreativeBudgetMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case percentageOfProfit
    case fixedMonthly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .percentageOfProfit: return "% do Lucro das Vendas"
        case .fixedMonthly: return "Valor Fixo Mensal (R$)"
        }
    }
}

public enum ShelfStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case lowStock
    case champion
    case active
    case stagnant30
    case stagnant60
    case unusedNew

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .lowStock: return "Acabando"
        case .champion: return "Campeão"
        case .active: return "Girando"
        case .stagnant30: return "Parado 30d+"
        case .stagnant60: return "Parado 60d+"
        case .unusedNew: return "Novidade"
        }
    }

    public var isStagnant: Bool {
        self == .stagnant30 || self == .stagnant60
    }
}

public enum SampleUsageReason: String, Codable, CaseIterable, Identifiable, Sendable {
    case formulaTest
    case clientGift
    case damagedLoss

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .formulaTest: return "Teste de aroma"
        case .clientGift: return "Brinde / Mimo"
        case .damagedLoss: return "Quebra / Perda"
        }
    }
}
