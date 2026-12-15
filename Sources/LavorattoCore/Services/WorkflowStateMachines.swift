import Foundation

// MARK: - Sale Guided State Machine

public enum SaleWorkflowStep: Int, CaseIterable, Sendable, Equatable {
    case chooseSource
    case customize
    case customerAndPrice
    case done

    public var title: String {
        switch self {
        case .chooseSource: return "O que você vai vender?"
        case .customize: return "Como será montado?"
        case .customerAndPrice: return "Cliente e valor"
        case .done: return "Venda anotada"
        }
    }

    public var subtitle: String {
        switch self {
        case .chooseSource: return "Escolha se é sob encomenda, pronta-entrega ou desapego."
        case .customize: return "Troque a essência, a caixa ou o rótulo se precisar."
        case .customerAndPrice: return "O valor já vem calculado, mas você pode ajustar."
        case .done: return "Tudo salvo e o estoque já foi atualizado."
        }
    }
}

public struct SaleWorkflowMachine: Sendable, Equatable {
    public var step: SaleWorkflowStep = .chooseSource
    public var source: OrderKind = .madeToOrder
    public var formulaId: UUID?
    public var readyStockItemId: UUID?
    public var slotOverrides: [FormulaSlotRole: UUID] = [:]
    public var quantity: Int = 1
    public var customerName: String = ""
    public var unitPrice: Double = 0
    public var discountAmount: Double = 0
    public var paymentFeePercentage: Double = 4.0
    public var channel: SalesChannel = .whatsapp
    public var collectionId: UUID?
    public var alreadyDelivered: Bool = false

    public init(
        source: OrderKind = .madeToOrder,
        formulaId: UUID? = nil,
        readyStockItemId: UUID? = nil,
        paymentFeePercentage: Double = 4.0
    ) {
        self.source = source
        self.formulaId = formulaId
        self.readyStockItemId = readyStockItemId
        self.paymentFeePercentage = paymentFeePercentage
        self.alreadyDelivered = (source != .madeToOrder)
    }

    public var visibleSteps: [SaleWorkflowStep] {
        switch source {
        case .madeToOrder:
            return [.chooseSource, .customize, .customerAndPrice]
        case .readyStock, .clearance:
            return [.chooseSource, .customerAndPrice]
        }
    }

    public var currentStepNumber: Int {
        guard let idx = visibleSteps.firstIndex(of: step) else {
            return visibleSteps.count
        }
        return idx + 1
    }

    public var totalSteps: Int {
        visibleSteps.count
    }

    public func canAdvance(hasValidSelection: Bool) -> Bool {
        switch step {
        case .chooseSource:
            return hasValidSelection
        case .customize:
            return quantity >= 1
        case .customerAndPrice:
            return quantity >= 1 && unitPrice >= 0
        case .done:
            return false
        }
    }

    public mutating func selectSource(_ newSource: OrderKind) {
        source = newSource
        alreadyDelivered = (newSource != .madeToOrder)
    }

    public mutating func next(hasValidSelection: Bool) {
        guard canAdvance(hasValidSelection: hasValidSelection) else { return }
        switch step {
        case .chooseSource:
            step = (source == .madeToOrder) ? .customize : .customerAndPrice
        case .customize:
            step = .customerAndPrice
        case .customerAndPrice:
            step = .done
        case .done:
            break
        }
    }

    public mutating func back() {
        switch step {
        case .chooseSource:
            break
        case .customize:
            step = .chooseSource
        case .customerAndPrice:
            step = (source == .madeToOrder) ? .customize : .chooseSource
        case .done:
            step = .customerAndPrice
        }
    }
}

// MARK: - Purchase Guided State Machine

public enum PurchaseWorkflowStep: Int, CaseIterable, Sendable, Equatable {
    case chooseItem
    case quantityAndPrice
    case intentCheck
    case done

    public var title: String {
        switch self {
        case .chooseItem: return "O que você comprou?"
        case .quantityAndPrice: return "Quanto veio e quanto custou?"
        case .intentCheck: return "É reposição ou novidade?"
        case .done: return "Compra anotada"
        }
    }

    public var subtitle: String {
        switch self {
        case .chooseItem: return "Escolha um item da sua prateleira ou crie um novo agora."
        case .quantityAndPrice: return "Eu converto litros, pacotes e centos para você."
        case .intentCheck: return "Isso ajuda a separar sua verba criativa das compras de rotina."
        case .done: return "Seu estoque e o custo médio já foram atualizados."
        }
    }
}

public struct PurchaseWorkflowMachine: Sendable, Equatable {
    public var step: PurchaseWorkflowStep = .chooseItem
    public var ingredientId: UUID?
    public var isCreatingNewItem: Bool = false
    public var newItemName: String = ""
    public var newItemCategory: IngredientCategory = .essence
    public var newItemUnit: MeasurementUnit = .milliliter
    public var newItemMinimumStock: Double = 50

    public var packQuantity: Double = 1
    public var packUnit: PurchasePackUnit = .unit
    public var totalCost: Double = 0
    public var supplierName: String = ""
    public var purchasedAt: Date = Date()
    public var isNoveltySpend: Bool = false
    public var collectionId: UUID?

    public init(ingredientId: UUID? = nil, packUnit: PurchasePackUnit = .unit) {
        self.ingredientId = ingredientId
        self.packUnit = packUnit
    }

    public var visibleSteps: [PurchaseWorkflowStep] {
        [.chooseItem, .quantityAndPrice, .intentCheck]
    }

    public var currentStepNumber: Int {
        guard let idx = visibleSteps.firstIndex(of: step) else {
            return visibleSteps.count
        }
        return idx + 1
    }

    public var totalSteps: Int {
        visibleSteps.count
    }

    public var convertedBaseQuantity: Double {
        packUnit.toBaseQuantity(packQuantity)
    }

    public var computedUnitCost: Double {
        let base = convertedBaseQuantity
        guard base > 0 else { return 0 }
        return max(0, totalCost) / base
    }

    public func canAdvance() -> Bool {
        switch step {
        case .chooseItem:
            if isCreatingNewItem {
                return !newItemName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            return ingredientId != nil
        case .quantityAndPrice:
            return packQuantity > 0 && totalCost > 0
        case .intentCheck:
            return true
        case .done:
            return false
        }
    }

    public mutating func next() {
        guard canAdvance() else { return }
        switch step {
        case .chooseItem:
            step = .quantityAndPrice
        case .quantityAndPrice:
            step = .intentCheck
        case .intentCheck:
            step = .done
        case .done:
            break
        }
    }

    public mutating func back() {
        switch step {
        case .chooseItem:
            break
        case .quantityAndPrice:
            step = .chooseItem
        case .intentCheck:
            step = .quantityAndPrice
        case .done:
            step = .intentCheck
        }
    }
}

// MARK: - Formula Guided State Machine

public enum FormulaWorkflowStep: Int, CaseIterable, Sendable, Equatable {
    case basics
    case ingredients
    case pricing
    case done

    public var title: String {
        switch self {
        case .basics: return "Qual é o produto?"
        case .ingredients: return "O que vai dentro dele?"
        case .pricing: return "Quanto custa e por quanto vender?"
        case .done: return "Produto salvo no catálogo"
        }
    }

    public var subtitle: String {
        switch self {
        case .basics: return "Dê um nome carinhoso e escolha o tipo para eu sugerir a base."
        case .ingredients: return "Ajuste as quantidades em ml, g ou unidades."
        case .pricing: return "Escolha a margem que deixa você confortável."
        case .done: return "Você já pode simular combinações ou anotar encomendas."
        }
    }
}

public struct FormulaDraftSlot: Identifiable, Sendable, Equatable {
    public let id: UUID
    public var slotRole: FormulaSlotRole
    public var ingredientId: UUID
    public var quantity: Double

    public init(id: UUID = UUID(), slotRole: FormulaSlotRole, ingredientId: UUID, quantity: Double) {
        self.id = id
        self.slotRole = slotRole
        self.ingredientId = ingredientId
        self.quantity = quantity
    }
}

public struct FormulaWorkflowMachine: Sendable, Equatable {
    public var step: FormulaWorkflowStep = .basics
    public var editingFormulaId: UUID?
    public var name: String = ""
    public var productType: ProductType = .homeSpray
    public var volumeLabel: String = "250 ml"
    public var slots: [FormulaDraftSlot] = []
    public var wastePercentage: Double = 4.0
    public var targetMarginPercentage: Double = 55.0
    public var wholesaleDiscountPercentage: Double = 25.0
    public var paymentFeePercentage: Double = 4.0
    public var notes: String = ""

    public init(
        editingFormulaId: UUID? = nil,
        wastePercentage: Double = 4.0,
        targetMarginPercentage: Double = 55.0,
        paymentFeePercentage: Double = 4.0
    ) {
        self.editingFormulaId = editingFormulaId
        self.wastePercentage = wastePercentage
        self.targetMarginPercentage = targetMarginPercentage
        self.paymentFeePercentage = paymentFeePercentage
    }

    public var visibleSteps: [FormulaWorkflowStep] {
        [.basics, .ingredients, .pricing]
    }

    public var currentStepNumber: Int {
        guard let idx = visibleSteps.firstIndex(of: step) else {
            return visibleSteps.count
        }
        return idx + 1
    }

    public var totalSteps: Int {
        visibleSteps.count
    }

    public func canAdvance() -> Bool {
        switch step {
        case .basics:
            return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .ingredients:
            return !slots.isEmpty && slots.allSatisfy { $0.quantity > 0 }
        case .pricing:
            return true
        case .done:
            return false
        }
    }

    public mutating func next() {
        guard canAdvance() else { return }
        switch step {
        case .basics:
            step = .ingredients
        case .ingredients:
            step = .pricing
        case .pricing:
            step = .done
        case .done:
            break
        }
    }

    public mutating func back() {
        switch step {
        case .basics:
            break
        case .ingredients:
            step = .basics
        case .pricing:
            step = .ingredients
        case .done:
            step = .pricing
        }
    }

    public static func suggestedSlots(
        for type: ProductType,
        availableIngredients: [IngredientSnapshot]
    ) -> [FormulaDraftSlot] {
        guard !availableIngredients.isEmpty else { return [] }

        func pick(_ category: IngredientCategory, fallback: IngredientSnapshot? = availableIngredients.first) -> IngredientSnapshot? {
            availableIngredients.first { $0.category == category } ?? fallback
        }

        var result: [FormulaDraftSlot] = []
        switch type {
        case .homeSpray:
            if let base = pick(.baseLiquid) {
                result.append(FormulaDraftSlot(slotRole: .baseFormula, ingredientId: base.id, quantity: 210))
            }
            if let ess = pick(.essence) {
                result.append(FormulaDraftSlot(slotRole: .essence, ingredientId: ess.id, quantity: 35))
            }
            if let bottle = pick(.bottle) {
                result.append(FormulaDraftSlot(slotRole: .bottle, ingredientId: bottle.id, quantity: 1))
            }
            if let box = pick(.boxPackaging) {
                result.append(FormulaDraftSlot(slotRole: .packaging, ingredientId: box.id, quantity: 1))
            }
            if let label = pick(.labelRibbon) {
                result.append(FormulaDraftSlot(slotRole: .label, ingredientId: label.id, quantity: 1))
            }
        case .perfume:
            if let base = pick(.baseLiquid) {
                result.append(FormulaDraftSlot(slotRole: .baseFormula, ingredientId: base.id, quantity: 38))
            }
            if let ess = pick(.essence) {
                result.append(FormulaDraftSlot(slotRole: .essence, ingredientId: ess.id, quantity: 12))
            }
            if let bottle = pick(.bottle) {
                result.append(FormulaDraftSlot(slotRole: .bottle, ingredientId: bottle.id, quantity: 1))
            }
            if let label = pick(.labelRibbon) {
                result.append(FormulaDraftSlot(slotRole: .label, ingredientId: label.id, quantity: 1))
            }
        case .diffuser:
            if let base = pick(.baseLiquid) {
                result.append(FormulaDraftSlot(slotRole: .baseFormula, ingredientId: base.id, quantity: 165))
            }
            if let ess = pick(.essence) {
                result.append(FormulaDraftSlot(slotRole: .essence, ingredientId: ess.id, quantity: 35))
            }
            if let bottle = pick(.bottle) {
                result.append(FormulaDraftSlot(slotRole: .bottle, ingredientId: bottle.id, quantity: 1))
            }
            if let label = pick(.labelRibbon) {
                result.append(FormulaDraftSlot(slotRole: .label, ingredientId: label.id, quantity: 1))
            }
        case .candle, .kit, .other:
            if let ess = pick(.essence) {
                result.append(FormulaDraftSlot(slotRole: .essence, ingredientId: ess.id, quantity: 20))
            }
            if let box = pick(.boxPackaging) {
                result.append(FormulaDraftSlot(slotRole: .packaging, ingredientId: box.id, quantity: 1))
            }
            if let label = pick(.labelRibbon) {
                result.append(FormulaDraftSlot(slotRole: .label, ingredientId: label.id, quantity: 1))
            }
        }
        return result
    }
}

// MARK: - Kit & Favor Guided State Machine

public enum KitWorkflowStep: Int, CaseIterable, Sendable, Equatable {
    case selectProducts
    case packagingAndExtras
    case pricing
    case done

    public var title: String {
        switch self {
        case .selectProducts: return "O que vai dentro do Kit?"
        case .packagingAndExtras: return "Nome e embalagem especial"
        case .pricing: return "Quanto custa e por quanto vender?"
        case .done: return "Kit salvo nos seus Produtos"
        }
    }

    public var subtitle: String {
        switch self {
        case .selectProducts: return "Junte seus produtos prontos para presente ou lembrancinha."
        case .packagingAndExtras: return "Inclua caixa rígida, laço, sacola ou tag se tiver."
        case .pricing: return "Veja o custo do kit completo e simule lotes de lembrancinhas."
        case .done: return "Ele já aparece em Produtos pronto para orçamento e vendas."
        }
    }
}

public struct KitProductEntry: Identifiable, Sendable, Equatable {
    public let id: UUID
    public var formulaId: UUID
    public var quantity: Int

    public init(id: UUID = UUID(), formulaId: UUID, quantity: Int = 1) {
        self.id = id
        self.formulaId = formulaId
        self.quantity = quantity
    }
}

public struct KitExtraItem: Identifiable, Sendable, Equatable {
    public let id: UUID
    public var ingredientId: UUID
    public var slotRole: FormulaSlotRole
    public var quantity: Double

    public init(id: UUID = UUID(), ingredientId: UUID, slotRole: FormulaSlotRole = .packaging, quantity: Double = 1) {
        self.id = id
        self.ingredientId = ingredientId
        self.slotRole = slotRole
        self.quantity = quantity
    }
}

public struct KitWorkflowMachine: Sendable, Equatable {
    public var step: KitWorkflowStep = .selectProducts
    public var kitName: String = ""
    public var selectedProducts: [KitProductEntry] = []
    public var extraItems: [KitExtraItem] = []
    public var targetMarginPercentage: Double = 55.0
    public var wholesaleDiscountPercentage: Double = 20.0
    public var paymentFeePercentage: Double = 4.0
    public var wastePercentage: Double = 4.0
    public var batchSize: Int = 1

    public init(
        wastePercentage: Double = 4.0,
        targetMarginPercentage: Double = 55.0,
        paymentFeePercentage: Double = 4.0
    ) {
        self.wastePercentage = wastePercentage
        self.targetMarginPercentage = targetMarginPercentage
        self.paymentFeePercentage = paymentFeePercentage
    }

    public var visibleSteps: [KitWorkflowStep] {
        [.selectProducts, .packagingAndExtras, .pricing]
    }

    public var currentStepNumber: Int {
        guard let idx = visibleSteps.firstIndex(of: step) else {
            return visibleSteps.count
        }
        return idx + 1
    }

    public var totalSteps: Int {
        visibleSteps.count
    }

    public func canAdvance() -> Bool {
        switch step {
        case .selectProducts:
            return selectedProducts.contains { $0.quantity > 0 }
        case .packagingAndExtras:
            return !kitName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .pricing:
            return !kitName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .done:
            return false
        }
    }

    public mutating func next() {
        guard canAdvance() else { return }
        switch step {
        case .selectProducts:
            step = .packagingAndExtras
        case .packagingAndExtras:
            step = .pricing
        case .pricing:
            step = .done
        case .done:
            break
        }
    }

    public mutating func back() {
        switch step {
        case .selectProducts:
            break
        case .packagingAndExtras:
            step = .selectProducts
        case .pricing:
            step = .packagingAndExtras
        case .done:
            step = .pricing
        }
    }

    /// Combines product recipe items (scaled by product qty) + extra kit packaging,
    /// merging identical (ingredientId, slotRole) pairs into a single summed line.
    public static func flattenSlots(
        selectedProducts: [KitProductEntry],
        formulas: [FormulaSnapshot],
        extraItems: [KitExtraItem]
    ) -> [FormulaDraftSlot] {
        let formulaById = Dictionary(formulas.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        struct MergeKey: Hashable {
            let ingredientId: UUID
            let slotRole: FormulaSlotRole
        }

        var order: [MergeKey] = []
        var totals: [MergeKey: Double] = [:]

        func add(ingredientId: UUID, role: FormulaSlotRole, qty: Double) {
            guard qty > 0 else { return }
            let key = MergeKey(ingredientId: ingredientId, slotRole: role)
            if totals[key] == nil {
                order.append(key)
                totals[key] = qty
            } else {
                totals[key, default: 0] += qty
            }
        }

        for entry in selectedProducts where entry.quantity > 0 {
            guard let formula = formulaById[entry.formulaId] else { continue }
            for item in formula.items {
                add(ingredientId: item.ingredientId, role: item.slotRole, qty: item.quantity * Double(entry.quantity))
            }
        }

        for extra in extraItems where extra.quantity > 0 {
            add(ingredientId: extra.ingredientId, role: extra.slotRole, qty: extra.quantity)
        }

        return order.compactMap { key in
            guard let qty = totals[key] else { return nil }
            return FormulaDraftSlot(slotRole: key.slotRole, ingredientId: key.ingredientId, quantity: qty)
        }
    }
}

// MARK: - Repeat Order Factory

public extension SaleWorkflowMachine {
    static func repeating(
        order: OrderSnapshot,
        storedSlices: [IngredientUsageSlice],
        formula: FormulaSnapshot?,
        readyItemAvailable: Bool = false
    ) -> SaleWorkflowMachine {
        let effectiveSource: OrderKind
        if formula != nil && (order.kind == .madeToOrder || !readyItemAvailable) {
            effectiveSource = .madeToOrder
        } else {
            effectiveSource = order.kind
        }

        var machine = SaleWorkflowMachine(
            source: effectiveSource,
            formulaId: formula?.id ?? order.formulaId,
            readyStockItemId: order.readyStockItemId,
            paymentFeePercentage: order.paymentFeePercentage
        )
        machine.quantity = max(1, order.quantity)
        machine.customerName = order.customerName
        machine.unitPrice = order.unitSalePrice
        machine.discountAmount = order.discountAmount
        machine.channel = order.channel
        machine.collectionId = order.collectionId
        machine.alreadyDelivered = false

        // Reconstruct swappable overrides from stored slices
        if let formula, !storedSlices.isEmpty {
            let swappableItems = formula.items.filter { $0.slotRole.isModularSwappable }
            let defaultIds = Set(formula.items.map { $0.ingredientId })

            // Match by exact name/id or infer swappable role for non-default ingredients
            var overrides: [FormulaSlotRole: UUID] = [:]
            for slice in storedSlices where !defaultIds.contains(slice.ingredientId) {
                // Find matching swappable role not yet overridden
                for item in swappableItems where overrides[item.slotRole] == nil {
                    if let first = storedSlices.firstIndex(where: { $0.ingredientId == slice.ingredientId }),
                       first < formula.items.count {
                        let candidateRole = formula.items[first].slotRole
                        if candidateRole.isModularSwappable && overrides[candidateRole] == nil {
                            overrides[candidateRole] = slice.ingredientId
                            break
                        }
                    }
                    overrides[item.slotRole] = slice.ingredientId
                    break
                }
            }
            machine.slotOverrides = overrides
        }

        machine.step = .customerAndPrice
        return machine
    }
}

// MARK: - Friday 2-Minute Weekly Ritual State Machine

public enum WeeklyRitualStep: Int, CaseIterable, Sendable, Equatable {
    case checkSales
    case checkPurchasesAndExpenses
    case summary

    public var title: String {
        switch self {
        case .checkSales: return "Faltou anotar alguma venda da semana?"
        case .checkPurchasesAndExpenses: return "Teve alguma compra ou despesa?"
        case .summary: return "Resumo da sua semana"
        }
    }

    public var subtitle: String {
        switch self {
        case .checkSales: return "Confira rapidinho se todos os pedidos dos últimos 7 dias estão aqui."
        case .checkPurchasesAndExpenses: return "Insumos novos, caixas, rótulos, frete ou sacolas que você pagou."
        case .summary: return "Tudo em paz para fechar a semana da Lavoratto."
        }
    }
}

public struct WeeklySummary: Sendable, Equatable {
    public let weekStart: Date
    public let weekEnd: Date
    public let ordersCount: Int
    public let deliveredOrdersCount: Int
    public let unitsSold: Int
    public let grossRevenue: Double
    public let netProfit: Double
    public let purchasesCount: Int
    public let purchasesTotal: Double
    public let expensesCount: Int
    public let expensesTotal: Double
    public let topProductsSold: [String]

    public init(
        weekStart: Date,
        weekEnd: Date,
        ordersCount: Int,
        deliveredOrdersCount: Int,
        unitsSold: Int,
        grossRevenue: Double,
        netProfit: Double,
        purchasesCount: Int,
        purchasesTotal: Double,
        expensesCount: Int,
        expensesTotal: Double,
        topProductsSold: [String]
    ) {
        self.weekStart = weekStart
        self.weekEnd = weekEnd
        self.ordersCount = ordersCount
        self.deliveredOrdersCount = deliveredOrdersCount
        self.unitsSold = unitsSold
        self.grossRevenue = grossRevenue
        self.netProfit = netProfit
        self.purchasesCount = purchasesCount
        self.purchasesTotal = purchasesTotal
        self.expensesCount = expensesCount
        self.expensesTotal = expensesTotal
        self.topProductsSold = topProductsSold
    }
}

public struct WeeklyRitualMachine: Sendable, Equatable {
    public var step: WeeklyRitualStep = .checkSales

    public init(step: WeeklyRitualStep = .checkSales) {
        self.step = step
    }

    public var visibleSteps: [WeeklyRitualStep] {
        WeeklyRitualStep.allCases
    }

    public var currentStepNumber: Int {
        (visibleSteps.firstIndex(of: step) ?? 0) + 1
    }

    public var totalSteps: Int {
        visibleSteps.count
    }

    public mutating func next() {
        switch step {
        case .checkSales:
            step = .checkPurchasesAndExpenses
        case .checkPurchasesAndExpenses:
            step = .summary
        case .summary:
            break
        }
    }

    public mutating func back() {
        switch step {
        case .checkSales:
            break
        case .checkPurchasesAndExpenses:
            step = .checkSales
        case .summary:
            step = .checkPurchasesAndExpenses
        }
    }

    public static func summarizeWeek(
        endingAt now: Date = Date(),
        orders: [OrderSnapshot],
        purchases: [PurchaseSnapshot],
        expenses: [ExpenseSnapshot]
    ) -> WeeklySummary {
        let calendar = Calendar.current
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        let weekStart = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) ?? now

        func inWindow(_ date: Date) -> Bool {
            date >= weekStart && date < endOfToday
        }

        let weekOrders = orders.filter { inWindow($0.effectiveDate) }
        let delivered = weekOrders.filter { $0.status == .delivered }
        let weekPurchases = purchases.filter { inWindow($0.purchasedAt) }
        let weekExpenses = expenses.filter { inWindow($0.date) }

        let grossRevenue = delivered.reduce(0.0) { $0 + $1.grossAmount }
        let ordersProfit = delivered.reduce(0.0) { $0 + $1.netProfit }
        let expensesTotal = weekExpenses.reduce(0.0) { $0 + max(0, $1.amount) }
        let netProfit = ordersProfit - expensesTotal
        let unitsSold = weekOrders.reduce(0) { $0 + max(0, $1.quantity) }
        let purchasesTotal = weekPurchases.reduce(0.0) { $0 + max(0, $1.totalCost) }

        var productCounts: [String: Int] = [:]
        for order in weekOrders {
            productCounts[order.productName, default: 0] += max(1, order.quantity)
        }
        let topProducts = productCounts
            .sorted { $0.value > $1.value }
            .prefix(4)
            .map { "\($0.value)x \($0.key)" }

        return WeeklySummary(
            weekStart: weekStart,
            weekEnd: now,
            ordersCount: weekOrders.count,
            deliveredOrdersCount: delivered.count,
            unitsSold: unitsSold,
            grossRevenue: grossRevenue,
            netProfit: netProfit,
            purchasesCount: weekPurchases.count,
            purchasesTotal: purchasesTotal,
            expensesCount: weekExpenses.count,
            expensesTotal: expensesTotal,
            topProductsSold: topProducts
        )
    }
}

// MARK: - Start-From-Zero 2-Minute Onboarding State Machine

public enum OnboardingStep: Int, CaseIterable, Sendable, Equatable {
    case welcome
    case coreIngredients
    case revealPrice
    case done

    public var title: String {
        switch self {
        case .welcome: return "Vamos cadastrar o produto que você mais vende?"
        case .coreIngredients: return "O que vai nele e quanto você paga?"
        case .revealPrice: return "Olha quanto custa fazer e quanto rende ✨"
        case .done: return "Seu primeiro produto está no ar!"
        }
    }

    public var subtitle: String {
        switch self {
        case .welcome: return "Sem planilhas nem complicação — em 2 minutinhos você descobre o custo real dele."
        case .coreIngredients: return "Informe o tamanho e o preço da embalagem que você compra (eu faço a conta)."
        case .revealPrice: return "Compare com o preço que você cobra hoje e adicione uma foto se quiser."
        case .done: return "Agora a Lavoratto Fragrances já sabe seu custo real, estoque e lucro."
        }
    }
}

public struct OnboardingIngredientDraft: Identifiable, Sendable, Equatable {
    public let id: UUID
    public var name: String
    public var category: IngredientCategory
    public var slotRole: FormulaSlotRole
    public var baseUnit: MeasurementUnit
    public var usagePerProduct: Double
    public var packQuantity: Double
    public var packUnit: PurchasePackUnit
    public var packTotalPrice: Double
    public var isIncluded: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        category: IngredientCategory,
        slotRole: FormulaSlotRole,
        baseUnit: MeasurementUnit,
        usagePerProduct: Double,
        packQuantity: Double,
        packUnit: PurchasePackUnit,
        packTotalPrice: Double,
        isIncluded: Bool = true
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.slotRole = slotRole
        self.baseUnit = baseUnit
        self.usagePerProduct = usagePerProduct
        self.packQuantity = packQuantity
        self.packUnit = packUnit
        self.packTotalPrice = packTotalPrice
        self.isIncluded = isIncluded
    }

    public var baseQuantityInPack: Double {
        packUnit.toBaseQuantity(packQuantity)
    }

    public var computedUnitCost: Double {
        let base = baseQuantityInPack
        guard base > 0 else { return 0 }
        return max(0, packTotalPrice) / base
    }

    public var costPerProduct: Double {
        computedUnitCost * max(0, usagePerProduct)
    }
}

public struct OnboardingWorkflowMachine: Sendable, Equatable {
    public var step: OnboardingStep = .welcome
    public var productName: String = ""
    public var productType: ProductType = .homeSpray
    public var volumeLabel: String = "250 ml"
    public var draftIngredients: [OnboardingIngredientDraft] = []
    public var wastePercentage: Double = 4.0
    public var targetMarginPercentage: Double = 55.0
    public var paymentFeePercentage: Double = 4.0
    public var currentSellingPrice: Double?

    public init(productType: ProductType = .homeSpray) {
        self.productType = productType
        self.volumeLabel = Self.defaultVolumeLabel(for: productType)
        self.draftIngredients = Self.starterIngredients(for: productType)
    }

    public var visibleSteps: [OnboardingStep] {
        [.welcome, .coreIngredients, .revealPrice]
    }

    public var currentStepNumber: Int {
        guard let idx = visibleSteps.firstIndex(of: step) else {
            return visibleSteps.count
        }
        return idx + 1
    }

    public var totalSteps: Int {
        visibleSteps.count
    }

    public var includedIngredients: [OnboardingIngredientDraft] {
        draftIngredients.filter { $0.isIncluded && $0.usagePerProduct > 0 && $0.packQuantity > 0 }
    }

    public var costBreakdown: FormulaCostBreakdown {
        let pairs = includedIngredients.map { ($0.computedUnitCost, $0.usagePerProduct) }
        return PricingEngine.calculateFormulaCost(items: pairs, wastePercentage: wastePercentage)
    }

    public var pricingBreakdown: PricingBreakdown {
        PricingEngine.calculatePricing(
            unitCost: costBreakdown.totalUnitCost,
            targetMarginPercentage: targetMarginPercentage,
            paymentFeePercentage: paymentFeePercentage,
            customSalePrice: currentSellingPrice
        )
    }

    public mutating func changeProductType(_ newType: ProductType) {
        productType = newType
        volumeLabel = Self.defaultVolumeLabel(for: newType)
        draftIngredients = Self.starterIngredients(for: newType)
    }

    public func canAdvance() -> Bool {
        switch step {
        case .welcome:
            return !productName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .coreIngredients:
            return !includedIngredients.isEmpty
        case .revealPrice:
            return !includedIngredients.isEmpty
        case .done:
            return false
        }
    }

    public mutating func next() {
        guard canAdvance() else { return }
        switch step {
        case .welcome:
            step = .coreIngredients
        case .coreIngredients:
            step = .revealPrice
        case .revealPrice:
            step = .done
        case .done:
            break
        }
    }

    public mutating func back() {
        switch step {
        case .welcome:
            break
        case .coreIngredients:
            step = .welcome
        case .revealPrice:
            step = .coreIngredients
        case .done:
            step = .revealPrice
        }
    }

    public static func defaultVolumeLabel(for type: ProductType) -> String {
        switch type {
        case .homeSpray: return "250 ml"
        case .perfume: return "50 ml"
        case .diffuser: return "200 ml"
        case .candle: return "180 g"
        case .kit: return "Kit Presente"
        case .other: return "Unidade"
        }
    }

    public static func starterIngredients(for type: ProductType) -> [OnboardingIngredientDraft] {
        switch type {
        case .homeSpray:
            return [
                OnboardingIngredientDraft(name: "Álcool de Cereais", category: .baseLiquid, slotRole: .baseFormula, baseUnit: .milliliter, usagePerProduct: 210, packQuantity: 1, packUnit: .liter, packTotalPrice: 35),
                OnboardingIngredientDraft(name: "Essência Favorita", category: .essence, slotRole: .essence, baseUnit: .milliliter, usagePerProduct: 35, packQuantity: 100, packUnit: .milliliter, packTotalPrice: 42),
                OnboardingIngredientDraft(name: "Frasco + Válvula Spray", category: .bottle, slotRole: .bottle, baseUnit: .unit, usagePerProduct: 1, packQuantity: 10, packUnit: .unit, packTotalPrice: 90),
                OnboardingIngredientDraft(name: "Rótulo + Fita", category: .labelRibbon, slotRole: .label, baseUnit: .unit, usagePerProduct: 1, packQuantity: 50, packUnit: .unit, packTotalPrice: 110),
                OnboardingIngredientDraft(name: "Caixa Presente", category: .boxPackaging, slotRole: .packaging, baseUnit: .unit, usagePerProduct: 1, packQuantity: 10, packUnit: .unit, packTotalPrice: 70, isIncluded: false)
            ]
        case .perfume:
            return [
                OnboardingIngredientDraft(name: "Álcool de Cereais", category: .baseLiquid, slotRole: .baseFormula, baseUnit: .milliliter, usagePerProduct: 38, packQuantity: 1, packUnit: .liter, packTotalPrice: 35),
                OnboardingIngredientDraft(name: "Essência Fina", category: .essence, slotRole: .essence, baseUnit: .milliliter, usagePerProduct: 12, packQuantity: 100, packUnit: .milliliter, packTotalPrice: 54),
                OnboardingIngredientDraft(name: "Frasco Perfume 50ml", category: .bottle, slotRole: .bottle, baseUnit: .unit, usagePerProduct: 1, packQuantity: 10, packUnit: .unit, packTotalPrice: 115),
                OnboardingIngredientDraft(name: "Rótulo", category: .labelRibbon, slotRole: .label, baseUnit: .unit, usagePerProduct: 1, packQuantity: 50, packUnit: .unit, packTotalPrice: 110),
                OnboardingIngredientDraft(name: "Caixa Rígida", category: .boxPackaging, slotRole: .packaging, baseUnit: .unit, usagePerProduct: 1, packQuantity: 10, packUnit: .unit, packTotalPrice: 75, isIncluded: false)
            ]
        case .diffuser:
            return [
                OnboardingIngredientDraft(name: "Base p/ Difusor", category: .baseLiquid, slotRole: .baseFormula, baseUnit: .milliliter, usagePerProduct: 170, packQuantity: 1, packUnit: .liter, packTotalPrice: 42),
                OnboardingIngredientDraft(name: "Essência Favorita", category: .essence, slotRole: .essence, baseUnit: .milliliter, usagePerProduct: 30, packQuantity: 100, packUnit: .milliliter, packTotalPrice: 42),
                OnboardingIngredientDraft(name: "Frasco + Varetas", category: .bottle, slotRole: .bottle, baseUnit: .unit, usagePerProduct: 1, packQuantity: 10, packUnit: .unit, packTotalPrice: 95),
                OnboardingIngredientDraft(name: "Rótulo + Fita", category: .labelRibbon, slotRole: .label, baseUnit: .unit, usagePerProduct: 1, packQuantity: 50, packUnit: .unit, packTotalPrice: 110)
            ]
        case .candle, .kit, .other:
            return [
                OnboardingIngredientDraft(name: "Base / Cera", category: .baseLiquid, slotRole: .baseFormula, baseUnit: .gram, usagePerProduct: 160, packQuantity: 1, packUnit: .kilogram, packTotalPrice: 48),
                OnboardingIngredientDraft(name: "Essência", category: .essence, slotRole: .essence, baseUnit: .milliliter, usagePerProduct: 18, packQuantity: 100, packUnit: .milliliter, packTotalPrice: 45),
                OnboardingIngredientDraft(name: "Pote / Embalagem", category: .bottle, slotRole: .bottle, baseUnit: .unit, usagePerProduct: 1, packQuantity: 10, packUnit: .unit, packTotalPrice: 85),
                OnboardingIngredientDraft(name: "Rótulo", category: .labelRibbon, slotRole: .label, baseUnit: .unit, usagePerProduct: 1, packQuantity: 50, packUnit: .unit, packTotalPrice: 110)
            ]
        }
    }
}
