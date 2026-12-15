import AppKit
import LavorattoCore
import SwiftData
import SwiftUI

// MARK: - 1. Guided Sale Wizard (State Machine)

struct SaleWizardSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let formulas: [ProductFormula]
    let ingredients: [Ingredient]
    let readyStock: [ReadyStockItem]
    let collections: [ProductCollection]
    let settings: SettingsSnapshot

    var initialSource: OrderKind = .madeToOrder
    var preselectedFormulaId: UUID? = nil
    var preselectedOverrides: [FormulaSlotRole: UUID] = [:]
    var preselectedReadyItemId: UUID? = nil
    var repeatFromOrder: OrderRecord? = nil

    @State private var machine = SaleWorkflowMachine()
    @State private var copiedQuote = false

    private var ingredientById: [UUID: Ingredient] {
        Dictionary(ingredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var availableReadyItems: [ReadyStockItem] {
        readyStock.filter { $0.quantityAvailable > 0 }
    }

    private var selectedFormula: ProductFormula? {
        formulas.first { $0.id == machine.formulaId } ?? formulas.first
    }

    private var selectedReadyItem: ReadyStockItem? {
        availableReadyItems.first { $0.id == machine.readyStockItemId } ?? availableReadyItems.first
    }

    private var hasValidSelection: Bool {
        machine.source == .madeToOrder ? selectedFormula != nil : selectedReadyItem != nil
    }

    private var computedUnitCost: Double {
        if machine.source == .madeToOrder, let formula = selectedFormula {
            let pairs: [(Double, Double)] = formula.items.map { item in
                let ingId = machine.slotOverrides[item.slotRole] ?? item.ingredientId
                return (ingredientById[ingId]?.averageUnitCost ?? 0, item.quantity)
            }
            return PricingEngine.calculateFormulaCost(items: pairs, wastePercentage: formula.wastePercentage).totalUnitCost
        }
        return selectedReadyItem?.unitCost ?? 0
    }

    var body: some View {
        let progress = machine.step == .done
            ? 1.0
            : Double(machine.currentStepNumber) / Double(max(1, machine.totalSteps))

        GuidedStepContainer(
            eyebrow: machine.step == .done ? "CONCLUÍDO" : "PASSO \(machine.currentStepNumber) DE \(machine.totalSteps)",
            title: machine.step.title,
            subtitle: machine.step.subtitle,
            progress: progress,
            onClose: { dismiss() }
        ) {
            Group {
                switch machine.step {
                case .chooseSource:
                    chooseSourceStep
                case .customize:
                    customizeStep
                case .customerAndPrice:
                    customerAndPriceStep
                case .done:
                    doneStep
                }
            }
        } footer: {
            if machine.step == .done {
                HStack {
                    Button {
                        copyWhatsAppMessage()
                    } label: {
                        Text(copiedQuote ? "Mensagem copiada!" : "Copiar mensagem p/ WhatsApp")
                    }
                    .buttonStyle(AtelierQuietButtonStyle())
                    Spacer()
                    Button("Pronto") { dismiss() }
                        .buttonStyle(AtelierPrimaryButtonStyle())
                }
            } else {
                HStack {
                    if machine.step != .chooseSource {
                        Button("Voltar") { machine.back() }
                            .buttonStyle(AtelierQuietButtonStyle())
                    }
                    Spacer()
                    Button(machine.step == .customerAndPrice ? "Confirmar venda" : "Continuar") {
                        advanceWizard()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                    .disabled(!machine.canAdvance(hasValidSelection: hasValidSelection))
                }
            }
        }
        .frame(width: 540)
        .onAppear {
            if let repeatOrder = repeatFromOrder {
                let slices = (repeatOrder.usedIngredientSummaryJSON.data(using: .utf8))
                    .flatMap { try? JSONDecoder().decode([IngredientUsageSlice].self, from: $0) } ?? []
                let matchedFormula = formulas.first { $0.id == repeatOrder.formulaId }?.snapshot()
                let readyAvailable = repeatOrder.readyStockItemId.flatMap { rid in
                    availableReadyItems.first { $0.id == rid }
                } != nil
                machine = SaleWorkflowMachine.repeating(
                    order: repeatOrder.snapshot(),
                    storedSlices: slices,
                    formula: matchedFormula,
                    readyItemAvailable: readyAvailable
                )
            } else {
                machine = SaleWorkflowMachine(
                    source: initialSource,
                    formulaId: preselectedFormulaId ?? formulas.first?.id,
                    readyStockItemId: preselectedReadyItemId ?? availableReadyItems.first?.id,
                    paymentFeePercentage: settings.defaultPaymentFeePercentage
                )
                machine.slotOverrides = preselectedOverrides
                syncSuggestedPrice()
            }
        }
    }

    private var chooseSourceStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                sourceChoiceCard(.madeToOrder, glyph: .flacon, label: "Sob Encomenda", hint: "Você vai montar agora")
                sourceChoiceCard(.readyStock, glyph: .giftBox, label: "Pronta-Entrega", hint: "Já está pronto")
                sourceChoiceCard(.clearance, glyph: .tag, label: "Desapego", hint: "Preço de giro")
            }

            if machine.source == .madeToOrder {
                if formulas.isEmpty {
                    GentleNoteLine(glyph: .flacon, message: "Cadastre primeiro um produto para vender sob encomenda.")
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("QUAL PRODUTO?")
                            .microEyebrow()
                        if let current = selectedFormula {
                            AtelierDropdown(
                                items: formulas,
                                selection: Binding(
                                    get: { selectedFormula ?? current },
                                    set: {
                                        machine.formulaId = $0.id
                                        machine.slotOverrides.removeAll()
                                        syncSuggestedPrice()
                                    }
                                ),
                                title: { $0.name }
                            )
                        }
                    }
                }
            } else {
                if availableReadyItems.isEmpty {
                    GentleNoteLine(glyph: .giftBox, message: "Nenhum item disponível na pronta-entrega no momento.")
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("QUAL ITEM PRONTO?")
                            .microEyebrow()
                        if let currentReady = selectedReadyItem {
                            AtelierDropdown(
                                items: availableReadyItems,
                                selection: Binding(
                                    get: { selectedReadyItem ?? currentReady },
                                    set: {
                                        machine.readyStockItemId = $0.id
                                        syncSuggestedPrice()
                                    }
                                ),
                                title: { "\($0.productName) (\($0.quantityAvailable) un.)" }
                            )
                        }
                    }
                }
            }
        }
    }

    private var customizeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let formula = selectedFormula {
                ForEach(formula.items.filter { $0.slotRole.isModularSwappable }) { item in
                    let preferred = item.slotRole.preferredCategories
                    let options = ingredients.filter { preferred.contains($0.category) }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.slotRole.displayName.uppercased())
                            .microEyebrow()
                        let pool = options.isEmpty ? ingredients : options
                        if let fallbackIng = ingredientById[machine.slotOverrides[item.slotRole] ?? item.ingredientId] ?? pool.first {
                            AtelierDropdown(
                                items: pool,
                                selection: Binding(
                                    get: { ingredientById[machine.slotOverrides[item.slotRole] ?? item.ingredientId] ?? fallbackIng },
                                    set: {
                                        machine.slotOverrides[item.slotRole] = $0.id
                                        syncSuggestedPrice()
                                    }
                                ),
                                title: { $0.name }
                            )
                        }
                    }
                }
            }

            AtelierStepperRow(
                title: "Quantidade",
                value: $machine.quantity,
                range: 1...200,
                valueFormatter: { "\($0) un." }
            )
            .padding(.top, 4)

            if !collections.isEmpty {
                DisclosureGroup("Vincular a uma coleção (opcional)") {
                    AtelierOptionalDropdown(
                        items: collections,
                        selection: $machine.collectionId,
                        noneTitle: "Nenhuma coleção",
                        title: { $0.name }
                    )
                    .padding(.top, 6)
                }
                .font(.subheadline)
                .foregroundStyle(AtelierTheme.inkSecondary)
            }
        }
    }

    private var customerAndPriceStep: some View {
        let totalGross = max(0, Double(machine.quantity) * machine.unitPrice - machine.discountAmount)
        let netProfit = totalGross * (1 - machine.paymentFeePercentage / 100.0) - Double(machine.quantity) * computedUnitCost

        return VStack(alignment: .leading, spacing: 14) {
            if machine.source != .madeToOrder {
                let maxQty = max(1, selectedReadyItem?.quantityAvailable ?? 1)
                AtelierStepperRow(
                    title: "Quantidade",
                    value: $machine.quantity,
                    range: 1...maxQty,
                    valueFormatter: { "\($0) de \(maxQty)" }
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("NOME DA CLIENTE (OPCIONAL)")
                    .microEyebrow()
                TextField("Ex: Camila", text: $machine.customerName)
                    .atelierField()
            }

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("VALOR POR UNIDADE (R$)")
                        .microEyebrow()
                    TextField("0,00", value: $machine.unitPrice, format: .number)
                        .atelierField()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("CANAL")
                        .microEyebrow()
                    AtelierDropdown(
                        items: SalesChannel.allCases,
                        selection: $machine.channel,
                        title: { $0.displayName }
                    )
                }
            }

            AtelierToggleRow(title: "Já foi entregue e pago", isOn: $machine.alreadyDelivered)

            HStack {
                Text("Total: **\(AtelierFormat.brl(totalGross))**")
                Spacer()
                Text("Lucro estimado: **\(AtelierFormat.brl(netProfit))**")
                    .foregroundStyle(netProfit >= 0 ? AtelierTheme.positive : AtelierTheme.gentleWarm)
            }
            .font(.subheadline)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10).fill(AtelierTheme.surfaceSubtle))
        }
    }

    private var doneStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            GentleNoteLine(
                glyph: .sparkle,
                message: "\(machine.quantity)x \(currentProductName) para \(machine.customerName.isEmpty ? "Cliente Lavoratto" : machine.customerName) anotado com sucesso.",
                tint: AtelierTheme.positive,
                background: AtelierTheme.positiveTint
            )
        }
    }

    private func sourceChoiceCard(_ source: OrderKind, glyph: AtelierGlyph, label: String, hint: String) -> some View {
        let selected = machine.source == source
        return Button {
            machine.selectSource(source)
            syncSuggestedPrice()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                AtelierIcon(glyph, size: 18, color: selected ? AtelierTheme.accent : AtelierTheme.inkSecondary)
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AtelierTheme.inkPrimary)
                Text(hint)
                    .font(.caption2)
                    .foregroundStyle(AtelierTheme.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? AtelierTheme.accentTint : AtelierTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(selected ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: selected ? 1.4 : 0.8)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var currentProductName: String {
        machine.source == .madeToOrder
            ? (selectedFormula?.name ?? "Produto")
            : (selectedReadyItem?.productName ?? "Produto")
    }

    private var currentCustomizationSummary: String {
        guard machine.source == .madeToOrder, let formula = selectedFormula else {
            return selectedReadyItem?.customizationSummary ?? ""
        }
        return formula.items
            .filter { $0.slotRole.isModularSwappable }
            .compactMap { item in
                let ingId = machine.slotOverrides[item.slotRole] ?? item.ingredientId
                return ingredientById[ingId]?.name
            }
            .prefix(3)
            .joined(separator: " · ")
    }

    private func syncSuggestedPrice() {
        if machine.source == .madeToOrder, let formula = selectedFormula {
            machine.unitPrice = PricingEngine.calculatePricing(
                unitCost: computedUnitCost,
                targetMarginPercentage: formula.targetMarginPercentage,
                paymentFeePercentage: machine.paymentFeePercentage
            ).suggestedRetailPrice
        } else if let ready = selectedReadyItem {
            if machine.source == .clearance {
                machine.unitPrice = PricingEngine.clearancePricing(
                    unitCost: ready.unitCost,
                    paymentFeePercentage: machine.paymentFeePercentage
                ).suggestedQuickSalePrice
            } else {
                machine.unitPrice = ready.regularSalePrice
            }
        }
    }

    private func advanceWizard() {
        if machine.step == .customerAndPrice {
            persistSale()
        }
        machine.next(hasValidSelection: hasValidSelection)
    }

    private func persistSale() {
        let status: OrderStatus = machine.alreadyDelivered ? .delivered : .inProduction
        if machine.source == .madeToOrder, let formula = selectedFormula {
            let slices: [IngredientUsageSlice] = formula.items.compactMap { item in
                let ingId = machine.slotOverrides[item.slotRole] ?? item.ingredientId
                guard let ing = ingredientById[ingId] else { return nil }
                return IngredientUsageSlice(ingredientId: ing.id, ingredientName: ing.name, quantityPerUnit: item.quantity)
            }
            AtelierStoreActions.createMadeToOrder(
                context: context,
                customerName: machine.customerName,
                productName: formula.name,
                customizationSummary: currentCustomizationSummary,
                formulaId: formula.id,
                collectionId: machine.collectionId,
                quantity: machine.quantity,
                unitCost: computedUnitCost,
                unitSalePrice: machine.unitPrice,
                discountAmount: machine.discountAmount,
                paymentFeePercentage: machine.paymentFeePercentage,
                channel: machine.channel,
                status: status,
                usageSlices: slices,
                allIngredients: ingredients
            )
        } else if let ready = selectedReadyItem {
            AtelierStoreActions.sellReadyStockItem(
                context: context,
                item: ready,
                customerName: machine.customerName,
                quantity: machine.quantity,
                unitSalePrice: machine.unitPrice,
                discountAmount: machine.discountAmount,
                paymentFeePercentage: machine.paymentFeePercentage,
                channel: machine.channel,
                kind: machine.source,
                status: status
            )
        }
    }

    private func copyWhatsAppMessage() {
        let total = max(0, Double(machine.quantity) * machine.unitPrice - machine.discountAmount)
        let text = ExportService.whatsappQuoteText(
            productName: currentProductName,
            customizationSummary: currentCustomizationSummary,
            quantity: machine.quantity,
            unitPrice: machine.unitPrice,
            totalPrice: total,
            atelierName: settings.atelierName
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copiedQuote = true
    }
}

// MARK: - 2. Guided Purchase Wizard (State Machine)

struct PurchaseWizardSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let ingredients: [Ingredient]
    let collections: [ProductCollection]
    let purchases: [PurchaseRecord]
    let orders: [OrderRecord]
    let expenses: [ExpenseRecord]
    let settings: SettingsSnapshot
    var preselectedIngredient: Ingredient? = nil

    @State private var machine = PurchaseWorkflowMachine()
    @State private var searchText: String = ""

    private var selectedIngredient: Ingredient? {
        ingredients.first { $0.id == machine.ingredientId }
    }

    private var activeBaseUnit: MeasurementUnit {
        if machine.isCreatingNewItem {
            return machine.newItemUnit
        }
        return selectedIngredient?.unit ?? .unit
    }

    var body: some View {
        let progress = machine.step == .done
            ? 1.0
            : Double(machine.currentStepNumber) / Double(max(1, machine.totalSteps))

        GuidedStepContainer(
            eyebrow: machine.step == .done ? "CONCLUÍDO" : "PASSO \(machine.currentStepNumber) DE \(machine.totalSteps)",
            title: machine.step.title,
            subtitle: machine.step.subtitle,
            progress: progress,
            onClose: { dismiss() }
        ) {
            Group {
                switch machine.step {
                case .chooseItem:
                    chooseItemStep
                case .quantityAndPrice:
                    quantityAndPriceStep
                case .intentCheck:
                    intentCheckStep
                case .done:
                    doneStep
                }
            }
        } footer: {
            if machine.step == .done {
                HStack {
                    Spacer()
                    Button("Pronto") { dismiss() }
                        .buttonStyle(AtelierPrimaryButtonStyle())
                }
            } else {
                HStack {
                    if machine.step != .chooseItem {
                        Button("Voltar") { machine.back() }
                            .buttonStyle(AtelierQuietButtonStyle())
                    }
                    Spacer()
                    Button(machine.step == .intentCheck ? "Salvar compra" : "Continuar") {
                        advanceWizard()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                    .disabled(!machine.canAdvance())
                }
            }
        }
        .frame(width: 540)
        .onAppear {
            let initial = preselectedIngredient ?? ingredients.first
            machine = PurchaseWorkflowMachine(
                ingredientId: initial?.id,
                packUnit: PurchasePackUnit.defaultPackUnit(for: initial?.unit ?? .unit)
            )
            machine.isCreatingNewItem = ingredients.isEmpty
            machine.supplierName = initial?.supplierName ?? ""
        }
    }

    private var chooseItemStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            AtelierSegmentedControl(
                options: [false, true],
                selection: $machine.isCreatingNewItem,
                title: { $0 ? "+ Cadastrar item novo" : "Item já cadastrado" }
            )
            .onChange(of: machine.isCreatingNewItem) { _, creating in
                let targetUnit = creating ? machine.newItemUnit : (selectedIngredient?.unit ?? .unit)
                machine.packUnit = PurchasePackUnit.defaultPackUnit(for: targetUnit)
            }

            if machine.isCreatingNewItem {
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Nome (ex: Essência Flor de Figo)", text: $machine.newItemName)
                        .atelierField()

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("CATEGORIA").microEyebrow()
                            AtelierDropdown(
                                items: IngredientCategory.allCases,
                                selection: $machine.newItemCategory,
                                title: { $0.displayName }
                            )
                            .onChange(of: machine.newItemCategory) { _, newCat in
                                machine.newItemUnit = newCat.defaultMeasurementUnit
                                machine.packUnit = PurchasePackUnit.defaultPackUnit(for: machine.newItemUnit)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("MEDIDA").microEyebrow()
                            AtelierDropdown(
                                items: MeasurementUnit.allCases,
                                selection: $machine.newItemUnit,
                                title: { $0.shortLabel },
                                maxWidth: 110
                            )
                            .onChange(of: machine.newItemUnit) { _, newUnit in
                                machine.packUnit = PurchasePackUnit.defaultPackUnit(for: newUnit)
                            }
                        }
                    }
                }
            } else {
                TextField("Buscar na prateleira...", text: $searchText)
                    .atelierField()

                let filtered = ingredients.filter {
                    searchText.isEmpty || $0.name.localizedCaseInsensitiveContains(searchText)
                }
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(filtered) { ing in
                            let selected = machine.ingredientId == ing.id
                            Button {
                                machine.ingredientId = ing.id
                                machine.packUnit = PurchasePackUnit.defaultPackUnit(for: ing.unit)
                                machine.supplierName = ing.supplierName
                            } label: {
                                HStack {
                                    Text(ing.name)
                                        .font(.subheadline)
                                        .foregroundStyle(AtelierTheme.inkPrimary)
                                    Spacer()
                                    Text(AtelierFormat.quantity(ing.stockQuantity, unit: ing.unit))
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(selected ? AtelierTheme.accentTint : AtelierTheme.surface)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(selected ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: 0.8)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(height: 185)
            }
        }
    }

    private var quantityAndPriceStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("QUANTIDADE")
                        .microEyebrow()
                    TextField("1", value: $machine.packQuantity, format: .number)
                        .atelierField()
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("EMBALAGEM")
                        .microEyebrow()
                    AtelierDropdown(
                        items: PurchasePackUnit.compatiblePackUnits(for: activeBaseUnit),
                        selection: $machine.packUnit,
                        title: { $0.displayName }
                    )
                }
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("VALOR TOTAL PAGO (R$)")
                        .microEyebrow()
                    TextField("0,00", value: $machine.totalCost, format: .number)
                        .atelierField()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("FORNECEDOR (OPCIONAL)")
                        .microEyebrow()
                    TextField("Nome da loja", text: $machine.supplierName)
                        .atelierField()
                }
            }

            if machine.convertedBaseQuantity > 0 && machine.totalCost > 0 {
                GentleNoteLine(
                    glyph: .essenceDrop,
                    message: "Entram \(AtelierFormat.quantity(machine.convertedBaseQuantity, unit: activeBaseUnit)) • sai a \(AtelierFormat.unitCost(machine.computedUnitCost, unit: activeBaseUnit))",
                    tint: AtelierTheme.positive,
                    background: AtelierTheme.positiveTint
                )
            }
        }
    }

    private var intentCheckStep: some View {
        let monthSummary = FinancialCalculator.monthlySummary(
            month: machine.purchasedAt,
            orders: orders.map { $0.snapshot() },
            purchases: purchases.map { $0.snapshot() },
            expenses: expenses.map { $0.snapshot() },
            settings: settings
        )
        let targetCategory = machine.isCreatingNewItem
            ? machine.newItemCategory
            : (selectedIngredient?.category ?? .other)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                intentCard(isNovelty: false, title: "Reposição de rotina", subtitle: "Item que você já usa nas suas vendas.")
                intentCard(isNovelty: true, title: "Novidade ou teste", subtitle: "Entra na sua Verba Criativa do mês.")
            }

            if let nudge = ShelfAdvisor.purchaseNudge(
                category: targetCategory,
                ingredients: ingredients.map { $0.snapshot() },
                noveltySpendThisMonth: monthSummary.noveltyPurchases,
                creativeBudgetLimit: monthSummary.creativeBudgetAllowance,
                isNoveltySpend: machine.isNoveltySpend,
                warningDays: settings.stagnantWarningDays
            ) {
                GentleNoteLine(
                    glyph: .botanicalLeaf,
                    message: nudge.message,
                    tint: AtelierTheme.gentleWarm,
                    background: AtelierTheme.gentleWarmTint
                )
            }

            if !collections.isEmpty {
                DisclosureGroup("Vincular a uma coleção (opcional)") {
                    AtelierOptionalDropdown(
                        items: collections,
                        selection: $machine.collectionId,
                        noneTitle: "Nenhuma coleção",
                        title: { $0.name }
                    )
                    .padding(.top, 6)
                }
                .font(.subheadline)
                .foregroundStyle(AtelierTheme.inkSecondary)
            }
        }
    }

    private var doneStep: some View {
        let name = machine.isCreatingNewItem ? machine.newItemName : (selectedIngredient?.name ?? "Insumo")
        return GentleNoteLine(
            glyph: .sparkle,
            message: "\(name) atualizado com +\(AtelierFormat.quantity(machine.convertedBaseQuantity, unit: activeBaseUnit)).",
            tint: AtelierTheme.positive,
            background: AtelierTheme.positiveTint
        )
    }

    private func intentCard(isNovelty: Bool, title: String, subtitle: String) -> some View {
        let selected = machine.isNoveltySpend == isNovelty
        return Button {
            machine.isNoveltySpend = isNovelty
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AtelierTheme.inkPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(AtelierTheme.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selected ? AtelierTheme.accentTint : AtelierTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(selected ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: selected ? 1.4 : 0.8)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func advanceWizard() {
        if machine.step == .intentCheck {
            persistPurchase()
        }
        machine.next()
    }

    private func persistPurchase() {
        let targetIngredient: Ingredient
        if machine.isCreatingNewItem {
            let newIng = Ingredient(
                name: machine.newItemName.trimmingCharacters(in: .whitespacesAndNewlines),
                category: machine.newItemCategory,
                unit: machine.newItemUnit,
                stockQuantity: 0,
                minimumStock: machine.newItemMinimumStock,
                averageUnitCost: 0,
                supplierName: machine.supplierName,
                isNoveltyPurchase: machine.isNoveltySpend
            )
            context.insert(newIng)
            targetIngredient = newIng
        } else if let existing = selectedIngredient {
            targetIngredient = existing
        } else {
            return
        }

        AtelierStoreActions.registerPurchase(
            context: context,
            ingredient: targetIngredient,
            packQuantity: machine.packQuantity,
            packUnit: machine.packUnit,
            totalCost: machine.totalCost,
            supplierName: machine.supplierName,
            purchasedAt: machine.purchasedAt,
            isNoveltySpend: machine.isNoveltySpend,
            collectionId: machine.collectionId
        )
    }
}

// MARK: - 3. Guided Formula Wizard (State Machine)

struct FormulaWizardSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var editingFormula: ProductFormula? = nil
    let ingredients: [Ingredient]
    let settings: SettingsSnapshot
    var onSaved: ((ProductFormula) -> Void)? = nil

    @State private var machine = FormulaWorkflowMachine()
    @State private var imageData: Data? = nil

    private var ingredientById: [UUID: Ingredient] {
        Dictionary(ingredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var costBreakdown: FormulaCostBreakdown {
        let pairs: [(Double, Double)] = machine.slots.map { slot in
            (ingredientById[slot.ingredientId]?.averageUnitCost ?? 0, slot.quantity)
        }
        return PricingEngine.calculateFormulaCost(items: pairs, wastePercentage: machine.wastePercentage)
    }

    private var pricing: PricingBreakdown {
        PricingEngine.calculatePricing(
            unitCost: costBreakdown.totalUnitCost,
            targetMarginPercentage: machine.targetMarginPercentage,
            paymentFeePercentage: machine.paymentFeePercentage,
            wholesaleDiscountPercentage: machine.wholesaleDiscountPercentage
        )
    }

    var body: some View {
        let progress = machine.step == .done
            ? 1.0
            : Double(machine.currentStepNumber) / Double(max(1, machine.totalSteps))

        GuidedStepContainer(
            eyebrow: machine.step == .done ? "CONCLUÍDO" : "PASSO \(machine.currentStepNumber) DE \(machine.totalSteps)",
            title: machine.step.title,
            subtitle: machine.step.subtitle,
            progress: progress,
            onClose: { dismiss() }
        ) {
            Group {
                switch machine.step {
                case .basics:
                    basicsStep
                case .ingredients:
                    ingredientsStep
                case .pricing:
                    pricingStep
                case .done:
                    doneStep
                }
            }
        } footer: {
            if machine.step == .done {
                HStack {
                    Spacer()
                    Button("Pronto") { dismiss() }
                        .buttonStyle(AtelierPrimaryButtonStyle())
                }
            } else {
                HStack {
                    if machine.step != .basics {
                        Button("Voltar") { machine.back() }
                            .buttonStyle(AtelierQuietButtonStyle())
                    }
                    Spacer()
                    Button(machine.step == .pricing ? "Salvar produto" : "Continuar") {
                        advanceWizard()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                    .disabled(!machine.canAdvance())
                }
            }
        }
        .frame(width: 560)
        .onAppear {
            if let f = editingFormula {
                machine = FormulaWorkflowMachine(
                    editingFormulaId: f.id,
                    wastePercentage: f.wastePercentage,
                    targetMarginPercentage: f.targetMarginPercentage,
                    paymentFeePercentage: settings.defaultPaymentFeePercentage
                )
                machine.name = f.name
                machine.productType = f.productType
                machine.volumeLabel = f.volumeLabel
                machine.notes = f.notes
                imageData = f.imageData
                machine.slots = f.items.map {
                    FormulaDraftSlot(slotRole: $0.slotRole, ingredientId: $0.ingredientId, quantity: $0.quantity)
                }
            } else {
                machine = FormulaWorkflowMachine(
                    wastePercentage: settings.defaultWastePercentage,
                    targetMarginPercentage: settings.defaultTargetMarginPercentage,
                    paymentFeePercentage: settings.defaultPaymentFeePercentage
                )
                machine.slots = FormulaWorkflowMachine.suggestedSlots(
                    for: machine.productType,
                    availableIngredients: ingredients.map { $0.snapshot() }
                )
            }
        }
    }

    private var basicsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("NOME DO PRODUTO")
                    .microEyebrow()
                TextField("Ex: Home Spray Lavanda 250ml", text: $machine.name)
                    .atelierField()
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("TIPO")
                    .microEyebrow()
                AtelierDropdown(
                    items: ProductType.allCases,
                    selection: $machine.productType,
                    title: { $0.displayName }
                )
                .onChange(of: machine.productType) { _, newType in
                    if editingFormula == nil {
                        machine.slots = FormulaWorkflowMachine.suggestedSlots(
                            for: newType,
                            availableIngredients: ingredients.map { $0.snapshot() }
                        )
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("VOLUME OU TAMANHO")
                    .microEyebrow()
                TextField("Ex: 250 ml", text: $machine.volumeLabel)
                    .atelierField()
            }
        }
    }

    private var ingredientsStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            if ingredients.isEmpty {
                GentleNoteLine(glyph: .shelf, message: "Cadastre primeiro seus insumos em Prateleira para montar a receita.")
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach($machine.slots) { $slot in
                            HStack(spacing: 8) {
                                AtelierDropdown(
                                    items: FormulaSlotRole.allCases,
                                    selection: $slot.slotRole,
                                    title: { $0.displayName },
                                    maxWidth: 150
                                )

                                if let firstIng = ingredients.first {
                                    AtelierDropdown(
                                        items: ingredients,
                                        selection: Binding(
                                            get: { ingredientById[slot.ingredientId] ?? firstIng },
                                            set: { slot.ingredientId = $0.id }
                                        ),
                                        title: { "\($0.name) (\($0.unit.shortLabel))" }
                                    )
                                }

                                TextField("Qtd", value: $slot.quantity, format: .number)
                                    .atelierField()
                                    .frame(width: 68)

                                Button {
                                    machine.slots.removeAll { $0.id == slot.id }
                                } label: {
                                    Image(systemName: "minus.circle")
                                        .foregroundStyle(AtelierTheme.inkMuted)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxHeight: 200)

                HStack {
                    Button {
                        if let first = ingredients.first {
                            machine.slots.append(FormulaDraftSlot(slotRole: .essence, ingredientId: first.id, quantity: 1))
                        }
                    } label: {
                        Label("Adicionar item", systemImage: "plus")
                    }
                    .buttonStyle(AtelierQuietButtonStyle())
                    Spacer()
                    Text("Custo dos insumos: **\(AtelierFormat.brl(costBreakdown.rawSubtotal))**")
                        .font(.subheadline)
                        .foregroundStyle(AtelierTheme.inkSecondary)
                }
            }
        }
    }

    private var pricingStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 24) {
                QuietNumberBlock(eyebrow: "CUSTO REAL", value: AtelierFormat.brl(costBreakdown.totalUnitCost))
                QuietNumberBlock(eyebrow: "PREÇO SUGERIDO", value: AtelierFormat.brl(pricing.suggestedRetailPrice), valueColor: AtelierTheme.accent)
                QuietNumberBlock(eyebrow: "LUCRO / UN.", value: AtelierFormat.brl(pricing.netProfit), valueColor: AtelierTheme.positive)
            }
            .quietCard(padding: 18)

            HStack(spacing: 10) {
                marginPresetButton("Suave (45%)", margin: 45)
                marginPresetButton("Equilibrada (55%)", margin: 55)
                marginPresetButton("Boutique (65%)", margin: 65)
            }

            DisclosureGroup("Ajustar perda e taxa do cartão") {
                VStack(spacing: 10) {
                    HStack {
                        Text("Margem de perda (%)")
                        Spacer()
                        TextField("", value: $machine.wastePercentage, format: .number).frame(width: 70).textFieldStyle(.roundedBorder)
                    }
                    HStack {
                        Text("Taxa de pagamento (%)")
                        Spacer()
                        TextField("", value: $machine.paymentFeePercentage, format: .number).frame(width: 70).textFieldStyle(.roundedBorder)
                    }
                }
                .padding(.top, 8)
            }
            .font(.subheadline)
            .foregroundStyle(AtelierTheme.inkSecondary)

            ProductPhotoControl(imageData: $imageData, previewSize: 56)
        }
    }

    private var doneStep: some View {
        GentleNoteLine(
            glyph: .sparkle,
            message: "\(machine.name) salvo com custo de \(AtelierFormat.brl(costBreakdown.totalUnitCost)) e venda sugerida de \(AtelierFormat.brl(pricing.suggestedRetailPrice)).",
            tint: AtelierTheme.positive,
            background: AtelierTheme.positiveTint
        )
    }

    private func marginPresetButton(_ label: String, margin: Double) -> some View {
        let selected = abs(machine.targetMarginPercentage - margin) < 0.5
        return Button(label) {
            machine.targetMarginPercentage = margin
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .foregroundStyle(selected ? .white : AtelierTheme.inkPrimary)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(selected ? AtelierTheme.accent : AtelierTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(selected ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: 0.8)
        )
        .contentShape(RoundedRectangle(cornerRadius: 8))
        .buttonStyle(.plain)
    }

    private func advanceWizard() {
        if machine.step == .pricing {
            saveFormula()
        }
        machine.next()
    }

    private func saveFormula() {
        let target: ProductFormula
        if let editingFormula {
            target = editingFormula
            for old in editingFormula.items { context.delete(old) }
            editingFormula.items = []
        } else {
            target = ProductFormula(name: machine.name, productType: machine.productType)
            context.insert(target)
        }

        target.name = machine.name.trimmingCharacters(in: .whitespacesAndNewlines)
        target.productType = machine.productType
        target.volumeLabel = machine.volumeLabel
        target.wastePercentage = machine.wastePercentage
        target.targetMarginPercentage = machine.targetMarginPercentage
        target.wholesaleDiscountPercentage = machine.wholesaleDiscountPercentage
        target.notes = machine.notes
        target.imageData = imageData
        target.updatedAt = Date()

        target.items = machine.slots.compactMap { slot in
            guard let ing = ingredientById[slot.ingredientId], slot.quantity > 0 else { return nil }
            return FormulaItem(
                ingredientId: ing.id,
                ingredientName: ing.name,
                slotRole: slot.slotRole,
                quantity: slot.quantity,
                formula: target
            )
        }
        try? context.save()
        onSaved?(target)
    }
}

// MARK: - 4. Quick Expense Sheet

struct QuickExpenseSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let defaultDate: Date

    @State private var title: String = ""
    @State private var category: ExpenseCategory = .fixedOverhead
    @State private var amount: Double = 0
    @State private var date: Date = Date()

    var body: some View {
        GuidedStepContainer(
            eyebrow: "DESPESA",
            title: "Anotar uma despesa",
            subtitle: "MEI, frete, sacolas, gráfica ou outros custos do mês.",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("O QUE VOCÊ PAGOU?")
                        .microEyebrow()
                    TextField("Ex: Sacolas de papel kraft", text: $title)
                        .atelierField()
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CATEGORIA")
                            .microEyebrow()
                        AtelierDropdown(
                            items: ExpenseCategory.allCases,
                            selection: $category,
                            title: { $0.displayName }
                        )
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("VALOR (R$)")
                            .microEyebrow()
                        TextField("0,00", value: $amount, format: .number)
                            .atelierField()
                    }
                }

                DatePicker("Data", selection: $date, displayedComponents: .date)
                    .font(.subheadline)
            }
        } footer: {
            HStack {
                Spacer()
                Button("Cancelar") { dismiss() }
                    .buttonStyle(AtelierQuietButtonStyle())
                Button("Anotar despesa") {
                    let expense = ExpenseRecord(
                        title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                        category: category,
                        amount: max(0, amount),
                        date: date
                    )
                    context.insert(expense)
                    try? context.save()
                    dismiss()
                }
                .buttonStyle(AtelierPrimaryButtonStyle())
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || amount <= 0)
            }
        }
        .frame(width: 460)
        .onAppear { date = defaultDate }
    }
}
