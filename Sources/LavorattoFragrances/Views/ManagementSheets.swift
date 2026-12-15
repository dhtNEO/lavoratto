import AppKit
import LavorattoCore
import SwiftData
import SwiftUI

// MARK: - 1. Edit / Cancel Sale Sheet (Automatic Stock Reversal)

struct EditOrderSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let order: OrderRecord
    let allIngredients: [Ingredient]
    let readyStockItems: [ReadyStockItem]
    let allFormulas: [ProductFormula]
    var onRepeatOrder: ((OrderRecord) -> Void)? = nil

    @State private var customerName: String = ""
    @State private var quantity: Int = 1
    @State private var unitSalePrice: Double = 0
    @State private var discountAmount: Double = 0
    @State private var paymentFeePercentage: Double = 4.0
    @State private var channel: SalesChannel = .whatsapp
    @State private var status: OrderStatus = .inProduction
    @State private var showCancelConfirm = false

    var body: some View {
        let totalGross = max(0, Double(quantity) * unitSalePrice - discountAmount)
        let netProfit = totalGross * (1 - paymentFeePercentage / 100.0) - Double(quantity) * order.unitCost

        GuidedStepContainer(
            eyebrow: order.kind.displayName.uppercased(),
            title: "Editar ou cancelar venda",
            subtitle: "\(order.productName) · \(order.customizationSummary)",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("CLIENTE")
                        .microEyebrow()
                    TextField("Nome da cliente", text: $customerName)
                        .atelierField()
                }

                AtelierStepperRow(
                    title: "Quantidade",
                    value: $quantity,
                    range: 1...200,
                    valueFormatter: { "\($0) un." }
                )

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("VALOR POR UNIDADE (R$)")
                            .microEyebrow()
                        TextField("0,00", value: $unitSalePrice, format: .number)
                            .atelierField()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("DESCONTO TOTAL (R$)")
                            .microEyebrow()
                        TextField("0,00", value: $discountAmount, format: .number)
                            .atelierField()
                    }
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CANAL")
                            .microEyebrow()
                        AtelierDropdown(
                            items: SalesChannel.allCases,
                            selection: $channel,
                            title: { $0.displayName }
                        )
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SITUAÇÃO")
                            .microEyebrow()
                        AtelierDropdown(
                            items: OrderStatus.allCases,
                            selection: $status,
                            title: { $0.displayName }
                        )
                    }
                }

                HStack {
                    Text("Total: **\(AtelierFormat.brl(totalGross))**")
                    Spacer()
                    Text("Lucro estimado: **\(AtelierFormat.brl(netProfit))**")
                        .foregroundStyle(netProfit >= 0 ? AtelierTheme.positive : AtelierTheme.gentleWarm)
                }
                .font(.subheadline)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 10).fill(AtelierTheme.surfaceSubtle))

                if order.inventoryDeducted {
                    Text("Se você alterar a quantidade ou cancelar, eu devolvo ou ajusto os insumos na prateleira automaticamente.")
                        .font(.caption)
                        .foregroundStyle(AtelierTheme.inkSecondary)
                }
            }
        } footer: {
            HStack {
                Button("Cancelar venda", role: .destructive) {
                    showCancelConfirm = true
                }
                .buttonStyle(.plain)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AtelierTheme.gentleWarm)

                Spacer()

                Button("Fechar") { dismiss() }
                    .buttonStyle(AtelierQuietButtonStyle())

                if let onRepeatOrder {
                    Button("Vender igual") {
                        dismiss()
                        onRepeatOrder(order)
                    }
                    .buttonStyle(AtelierQuietButtonStyle())
                }

                Button("Salvar alterações") {
                    AtelierStoreActions.updateOrder(
                        context: context,
                        order: order,
                        customerName: customerName,
                        quantity: quantity,
                        unitSalePrice: unitSalePrice,
                        discountAmount: discountAmount,
                        paymentFeePercentage: paymentFeePercentage,
                        channel: channel,
                        status: status,
                        allIngredients: allIngredients,
                        readyStockItems: readyStockItems,
                        allFormulas: allFormulas
                    )
                    dismiss()
                }
                .buttonStyle(AtelierPrimaryButtonStyle())
            }
        }
        .frame(width: 520)
        .onAppear {
            customerName = order.customerName
            quantity = order.quantity
            unitSalePrice = order.unitSalePrice
            discountAmount = order.discountAmount
            paymentFeePercentage = order.paymentFeePercentage
            channel = order.channel
            status = order.status
        }
        .alert("Cancelar esta venda?", isPresented: $showCancelConfirm) {
            Button("Manter venda", role: .cancel) {}
            Button("Sim, cancelar e estornar", role: .destructive) {
                AtelierStoreActions.cancelOrder(
                    context: context,
                    order: order,
                    allIngredients: allIngredients,
                    readyStockItems: readyStockItems,
                    allFormulas: allFormulas
                )
                dismiss()
            }
        } message: {
            Text("Os insumos ou peças de pronta-entrega voltam automaticamente para a prateleira.")
        }
    }
}

// MARK: - 2. Edit / Cancel Purchase Sheet (Automatic Weighted-Cost Reversal)

struct EditPurchaseSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let purchase: PurchaseRecord
    let collections: [ProductCollection]
    let allIngredients: [Ingredient]

    @State private var packQuantity: Double = 1
    @State private var packUnit: PurchasePackUnit = .unit
    @State private var totalCost: Double = 0
    @State private var supplierName: String = ""
    @State private var purchasedAt: Date = Date()
    @State private var isNoveltySpend: Bool = false
    @State private var collectionId: UUID?
    @State private var showCancelConfirm = false

    private var linkedIngredient: Ingredient? {
        allIngredients.first { $0.id == purchase.ingredientId }
    }

    private var baseUnit: MeasurementUnit {
        linkedIngredient?.unit ?? purchase.packUnit.compatibleBaseUnit
    }

    var body: some View {
        let converted = packUnit.toBaseQuantity(packQuantity)
        let newUnitCost = converted > 0 ? totalCost / converted : 0

        GuidedStepContainer(
            eyebrow: "COMPRA NA PRATELEIRA",
            title: "Corrigir ou cancelar compra",
            subtitle: purchase.ingredientName,
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("QUANTIDADE")
                            .microEyebrow()
                        TextField("1", value: $packQuantity, format: .number)
                            .atelierField()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("EMBALAGEM")
                            .microEyebrow()
                        AtelierDropdown(
                            items: PurchasePackUnit.compatiblePackUnits(for: baseUnit),
                            selection: $packUnit,
                            title: { $0.displayName }
                        )
                    }
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("VALOR TOTAL PAGO (R$)")
                            .microEyebrow()
                        TextField("0,00", value: $totalCost, format: .number)
                            .atelierField()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("FORNECEDOR")
                            .microEyebrow()
                        TextField("Loja", text: $supplierName)
                            .atelierField()
                    }
                }

                if converted > 0 && totalCost > 0 {
                    GentleNoteLine(
                        glyph: .essenceDrop,
                        message: "Entram \(AtelierFormat.quantity(converted, unit: baseUnit)) · sai a \(AtelierFormat.unitCost(newUnitCost, unit: baseUnit))",
                        tint: AtelierTheme.positive,
                        background: AtelierTheme.positiveTint
                    )
                }

                AtelierToggleRow(
                    title: "Conta como novidade / teste",
                    subtitle: "Entra na Verba Criativa do mês",
                    isOn: $isNoveltySpend
                )

                DatePicker("Data da compra", selection: $purchasedAt, displayedComponents: .date)
                    .font(.subheadline)

                if !collections.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("COLEÇÃO (OPCIONAL)")
                            .microEyebrow()
                        AtelierOptionalDropdown(
                            items: collections,
                            selection: $collectionId,
                            noneTitle: "Nenhuma coleção",
                            title: { $0.name }
                        )
                    }
                }
            }
        } footer: {
            HStack {
                Button("Cancelar compra", role: .destructive) {
                    showCancelConfirm = true
                }
                .buttonStyle(.plain)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AtelierTheme.gentleWarm)

                Spacer()

                Button("Fechar") { dismiss() }
                    .buttonStyle(AtelierQuietButtonStyle())

                Button("Salvar ajuste") {
                    AtelierStoreActions.updatePurchase(
                        context: context,
                        purchase: purchase,
                        packQuantity: packQuantity,
                        packUnit: packUnit,
                        totalCost: totalCost,
                        supplierName: supplierName,
                        purchasedAt: purchasedAt,
                        isNoveltySpend: isNoveltySpend,
                        collectionId: collectionId,
                        allIngredients: allIngredients
                    )
                    dismiss()
                }
                .buttonStyle(AtelierPrimaryButtonStyle())
                .disabled(packQuantity <= 0 || totalCost <= 0)
            }
        }
        .frame(width: 520)
        .onAppear {
            packQuantity = purchase.packQuantity
            packUnit = purchase.packUnit
            totalCost = purchase.totalCost
            supplierName = purchase.supplierName
            purchasedAt = purchase.purchasedAt
            isNoveltySpend = purchase.isNoveltySpend
            collectionId = purchase.collectionId
        }
        .alert("Cancelar esta compra?", isPresented: $showCancelConfirm) {
            Button("Manter compra", role: .cancel) {}
            Button("Sim, cancelar e estornar", role: .destructive) {
                AtelierStoreActions.cancelPurchase(
                    context: context,
                    purchase: purchase,
                    allIngredients: allIngredients
                )
                dismiss()
            }
        } message: {
            Text("A quantidade comprada será retirada da prateleira e o custo médio recalculado.")
        }
    }
}

// MARK: - 3. Sample / Gift Usage Sheet ("Usei para Teste ou Brinde")

struct SampleUsageSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let ingredient: Ingredient
    let onSaved: (String) -> Void

    @State private var quantityUsed: Double = 10
    @State private var reason: SampleUsageReason = .formulaTest
    @State private var notes: String = ""

    var body: some View {
        let estimatedCost = max(0, quantityUsed) * max(0, ingredient.averageUnitCost)

        GuidedStepContainer(
            eyebrow: "TESTES & BRINDES",
            title: "Usei para teste ou brinde",
            subtitle: "\(ingredient.name) · Disponível: \(AtelierFormat.quantity(ingredient.stockQuantity, unit: ingredient.unit))",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("MOTIVO")
                        .microEyebrow()
                    HStack(spacing: 8) {
                        ForEach(SampleUsageReason.allCases) { r in
                            let selected = reason == r
                            Button(r.displayName) {
                                reason = r
                            }
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(selected ? .white : AtelierTheme.inkPrimary)
                            .background(RoundedRectangle(cornerRadius: 9).fill(selected ? AtelierTheme.accent : AtelierTheme.surface))
                            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(selected ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: 0.8))
                            .contentShape(RoundedRectangle(cornerRadius: 9))
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("QUANTIDADE USADA (\(ingredient.unit.shortLabel.uppercased()))")
                            .microEyebrow()
                        TextField("10", value: $quantityUsed, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 140)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("OBSERVAÇÃO (OPCIONAL)")
                            .microEyebrow()
                        TextField("Ex: Amostra p/ cliente", text: $notes)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                GentleNoteLine(
                    glyph: .botanicalLeaf,
                    message: "Custo deste uso: \(AtelierFormat.brl(estimatedCost)). O estoque é atualizado sem misturar com o lucro das suas vendas.",
                    tint: AtelierTheme.inkSecondary,
                    background: AtelierTheme.surfaceSubtle
                )
            }
        } footer: {
            HStack {
                Spacer()
                Button("Cancelar") { dismiss() }
                    .buttonStyle(AtelierQuietButtonStyle())
                Button("Registrar uso") {
                    AtelierStoreActions.recordSampleOrGiftUsage(
                        context: context,
                        ingredient: ingredient,
                        quantityUsed: quantityUsed,
                        reason: reason,
                        notes: notes
                    )
                    onSaved("Baixa de \(AtelierFormat.quantity(quantityUsed, unit: ingredient.unit)) anotada como \(reason.displayName.lowercased()).")
                    dismiss()
                }
                .buttonStyle(AtelierPrimaryButtonStyle())
                .disabled(quantityUsed <= 0)
            }
        }
        .frame(width: 500)
        .onAppear {
            quantityUsed = ingredient.unit == .unit ? 1 : 10
        }
    }
}

// MARK: - 4. Kit & Favor Wizard (State Machine)

struct KitWizardSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let formulas: [ProductFormula]
    let ingredients: [Ingredient]
    let settings: SettingsSnapshot
    let onSaved: (ProductFormula) -> Void

    @State private var machine = KitWorkflowMachine()
    @State private var imageData: Data? = nil
    @State private var copiedQuote = false

    private var availableBaseFormulas: [ProductFormula] {
        formulas.filter { $0.productType != .kit }
    }

    private var ingredientById: [UUID: Ingredient] {
        Dictionary(ingredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var formulaSnapshots: [FormulaSnapshot] {
        formulas.map { $0.snapshot() }
    }

    private var flattenedSlots: [FormulaDraftSlot] {
        KitWorkflowMachine.flattenSlots(
            selectedProducts: machine.selectedProducts,
            formulas: formulaSnapshots,
            extraItems: machine.extraItems
        )
    }

    private var kitCost: FormulaCostBreakdown {
        let pairs: [(Double, Double)] = flattenedSlots.map { slot in
            (ingredientById[slot.ingredientId]?.averageUnitCost ?? 0, slot.quantity)
        }
        return PricingEngine.calculateFormulaCost(items: pairs, wastePercentage: machine.wastePercentage)
    }

    private var kitPricing: PricingBreakdown {
        PricingEngine.calculatePricing(
            unitCost: kitCost.totalUnitCost,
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
                case .selectProducts:
                    selectProductsStep
                case .packagingAndExtras:
                    packagingStep
                case .pricing:
                    pricingStep
                case .done:
                    doneStep
                }
            }
        } footer: {
            if machine.step == .done {
                HStack {
                    Button(copiedQuote ? "Mensagem copiada!" : "Copiar orçamento pro WhatsApp") {
                        copyKitQuote()
                    }
                    .buttonStyle(AtelierQuietButtonStyle())
                    Spacer()
                    Button("Pronto") { dismiss() }
                        .buttonStyle(AtelierPrimaryButtonStyle())
                }
            } else {
                HStack {
                    if machine.step != .selectProducts {
                        Button("Voltar") { machine.back() }
                            .buttonStyle(AtelierQuietButtonStyle())
                    }
                    Spacer()
                    Button(machine.step == .pricing ? "Salvar kit" : "Continuar") {
                        advanceWizard()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                    .disabled(!machine.canAdvance())
                }
            }
        }
        .frame(width: 560)
        .onAppear {
            machine = KitWorkflowMachine(
                wastePercentage: settings.defaultWastePercentage,
                targetMarginPercentage: settings.defaultTargetMarginPercentage,
                paymentFeePercentage: settings.defaultPaymentFeePercentage
            )
        }
    }

    private var selectProductsStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            if availableBaseFormulas.isEmpty {
                GentleNoteLine(glyph: .flacon, message: "Cadastre ao menos um produto individual antes de montar um kit.")
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(availableBaseFormulas) { formula in
                            let currentQty = quantityForFormula(formula.id)
                            HStack(spacing: 12) {
                                AtelierIcon(.flacon, size: 17, color: currentQty > 0 ? AtelierTheme.accent : AtelierTheme.inkSecondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(formula.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AtelierTheme.inkPrimary)
                                    Text(formula.productType.displayName)
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)
                                }
                                Spacer()
                                HStack(spacing: 10) {
                                    Button {
                                        setQuantity(for: formula.id, qty: max(0, currentQty - 1))
                                    } label: {
                                        Image(systemName: "minus.circle")
                                            .foregroundStyle(currentQty > 0 ? AtelierTheme.inkPrimary : AtelierTheme.inkMuted)
                                    }
                                    .buttonStyle(.plain)

                                    Text("\(currentQty)")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(width: 24)

                                    Button {
                                        setQuantity(for: formula.id, qty: currentQty + 1)
                                    } label: {
                                        Image(systemName: "plus.circle")
                                            .foregroundStyle(AtelierTheme.accent)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(currentQty > 0 ? AtelierTheme.accentTint : AtelierTheme.surface))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(currentQty > 0 ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: 0.8))
                        }
                    }
                }
                .frame(maxHeight: 240)
            }
        }
    }

    private var packagingStep: some View {
        let extraCandidates = ingredients.filter {
            $0.category == .boxPackaging || $0.category == .labelRibbon || $0.category == .other
        }
        let pickerOptions = extraCandidates.isEmpty ? ingredients : extraCandidates

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("NOME DO KIT OU LEMBRANCINHA")
                    .microEyebrow()
                TextField("Ex: Kit Boas-Vindas (Spray + Difusor)", text: $machine.kitName)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("EMBALAGEM EXTRA DO KIT (OPCIONAL)")
                    .microEyebrow()

                ForEach($machine.extraItems) { $extra in
                    HStack(spacing: 8) {
                        if let firstExtra = pickerOptions.first {
                            AtelierDropdown(
                                items: pickerOptions,
                                selection: Binding(
                                    get: { pickerOptions.first(where: { $0.id == extra.ingredientId }) ?? firstExtra },
                                    set: { extra.ingredientId = $0.id }
                                ),
                                title: { "\($0.name) (\(AtelierFormat.brl($0.averageUnitCost)))" }
                            )
                        }

                        TextField("Qtd", value: $extra.quantity, format: .number)
                            .atelierField()
                            .frame(width: 65)

                        Button {
                            machine.extraItems.removeAll { $0.id == extra.id }
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(AtelierTheme.inkMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let firstExtra = pickerOptions.first {
                    Button {
                        machine.extraItems.append(
                            KitExtraItem(
                                ingredientId: firstExtra.id,
                                slotRole: firstExtra.category == .labelRibbon ? .label : .packaging,
                                quantity: 1
                            )
                        )
                    } label: {
                        Label("Adicionar caixa, fita ou tag", systemImage: "plus")
                    }
                    .buttonStyle(AtelierQuietButtonStyle())
                }
            }
        }
    }

    private var pricingStep: some View {
        let batchQty = max(1, machine.batchSize)
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 24) {
                QuietNumberBlock(eyebrow: "CUSTO DO KIT", value: AtelierFormat.brl(kitCost.totalUnitCost))
                QuietNumberBlock(eyebrow: "PREÇO SUGERIDO", value: AtelierFormat.brl(kitPricing.suggestedRetailPrice), valueColor: AtelierTheme.accent)
                QuietNumberBlock(eyebrow: "LUCRO / KIT", value: AtelierFormat.brl(kitPricing.netProfit), valueColor: AtelierTheme.positive)
            }
            .quietCard(padding: 18)

            HStack(spacing: 10) {
                marginPreset("Suave (45%)", 45)
                marginPreset("Equilibrada (55%)", 55)
                marginPreset("Boutique (65%)", 65)
            }

            DisclosureGroup("Simular lote de lembrancinhas (\(batchQty) un.)") {
                VStack(alignment: .leading, spacing: 8) {
                    AtelierStepperRow(
                        title: "Quantidade do pedido",
                        value: $machine.batchSize,
                        range: 1...200,
                        valueFormatter: { "\($0) kits" }
                    )
                    HStack {
                        Text("Custo total do lote: **\(AtelierFormat.brl(kitCost.totalUnitCost * Double(batchQty)))**")
                        Spacer()
                        Text("Lucro total: **\(AtelierFormat.brl(kitPricing.netProfit * Double(batchQty)))**")
                            .foregroundStyle(AtelierTheme.positive)
                    }
                    .font(.caption)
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
            glyph: .giftBox,
            message: "\(machine.kitName) salvo em Produtos com custo de \(AtelierFormat.brl(kitCost.totalUnitCost)) e preço sugerido de \(AtelierFormat.brl(kitPricing.suggestedRetailPrice)).",
            tint: AtelierTheme.positive,
            background: AtelierTheme.positiveTint
        )
    }

    private func marginPreset(_ label: String, _ margin: Double) -> some View {
        let selected = abs(machine.targetMarginPercentage - margin) < 0.5
        return Button(label) { machine.targetMarginPercentage = margin }
            .font(.caption.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(selected ? .white : AtelierTheme.inkPrimary)
            .background(RoundedRectangle(cornerRadius: 8).fill(selected ? AtelierTheme.accent : AtelierTheme.surface))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(selected ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: 0.8))
            .buttonStyle(.plain)
    }

    private func quantityForFormula(_ id: UUID) -> Int {
        machine.selectedProducts.first(where: { $0.formulaId == id })?.quantity ?? 0
    }

    private func setQuantity(for id: UUID, qty: Int) {
        if let idx = machine.selectedProducts.firstIndex(where: { $0.formulaId == id }) {
            if qty <= 0 {
                machine.selectedProducts.remove(at: idx)
            } else {
                machine.selectedProducts[idx].quantity = qty
            }
        } else if qty > 0 {
            machine.selectedProducts.append(KitProductEntry(formulaId: id, quantity: qty))
        }
    }

    private func advanceWizard() {
        if machine.step == .selectProducts && machine.kitName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let names = machine.selectedProducts.compactMap { entry in
                availableBaseFormulas.first(where: { $0.id == entry.formulaId })?.name
            }
            if !names.isEmpty {
                machine.kitName = "Kit " + names.prefix(2).joined(separator: " + ")
            }
        }
        if machine.step == .pricing {
            saveKit()
        }
        machine.next()
    }

    private func saveKit() {
        let kit = ProductFormula(
            name: machine.kitName.trimmingCharacters(in: .whitespacesAndNewlines),
            productType: .kit,
            volumeLabel: "Kit Presente",
            wastePercentage: machine.wastePercentage,
            targetMarginPercentage: machine.targetMarginPercentage,
            wholesaleDiscountPercentage: machine.wholesaleDiscountPercentage,
            notes: "Kit montado com \(machine.selectedProducts.reduce(0) { $0 + $1.quantity }) item(ns).",
            imageData: imageData
        )
        context.insert(kit)
        kit.items = flattenedSlots.compactMap { slot in
            guard let ing = ingredientById[slot.ingredientId], slot.quantity > 0 else { return nil }
            return FormulaItem(
                ingredientId: ing.id,
                ingredientName: ing.name,
                slotRole: slot.slotRole,
                quantity: slot.quantity,
                formula: kit
            )
        }
        try? context.save()
        onSaved(kit)
    }

    private func copyKitQuote() {
        let qty = max(1, machine.batchSize)
        let text = ExportService.whatsappQuoteText(
            productName: machine.kitName,
            customizationSummary: "Kit artesanal montado sob encomenda",
            quantity: qty,
            unitPrice: kitPricing.suggestedRetailPrice,
            totalPrice: kitPricing.suggestedRetailPrice * Double(qty),
            atelierName: settings.atelierName
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copiedQuote = true
    }
}
