import LavorattoCore
import SwiftData
import SwiftUI

struct StartFromZeroOnboardingSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let settings: SettingsSnapshot
    let onCompleted: (ProductFormula) -> Void

    @State private var machine = OnboardingWorkflowMachine()
    @State private var currentSellingPriceText: String = ""
    @State private var imageData: Data?
    @State private var createdFormula: ProductFormula?

    var body: some View {
        let progress = machine.step == .done
            ? 1.0
            : Double(machine.currentStepNumber) / Double(max(1, machine.totalSteps))

        GuidedStepContainer(
            eyebrow: machine.step == .done ? "TUDO PRONTO" : "COMEÇANDO DO ZERO · PASSO \(machine.currentStepNumber) DE \(machine.totalSteps)",
            title: machine.step.title,
            subtitle: machine.step.subtitle,
            progress: progress,
            onClose: { dismiss() }
        ) {
            Group {
                switch machine.step {
                case .welcome:
                    welcomeStep
                case .coreIngredients:
                    ingredientsStep
                case .revealPrice:
                    revealStep
                case .done:
                    doneStep
                }
            }
        } footer: {
            if machine.step == .done {
                HStack {
                    Spacer()
                    Button("Ver meu produto") {
                        if let createdFormula {
                            onCompleted(createdFormula)
                        }
                        dismiss()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                }
            } else {
                HStack {
                    if machine.step != .welcome {
                        Button("Voltar") { machine.back() }
                            .buttonStyle(AtelierQuietButtonStyle())
                    }
                    Spacer()
                    Button(machine.step == .revealPrice ? "Salvar meu primeiro produto" : "Continuar") {
                        advanceOnboarding()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                    .disabled(!machine.canAdvance())
                }
            }
        }
        .frame(width: 610)
        .onAppear {
            machine = OnboardingWorkflowMachine()
            machine.wastePercentage = settings.defaultWastePercentage
            machine.targetMarginPercentage = settings.defaultTargetMarginPercentage
            machine.paymentFeePercentage = settings.defaultPaymentFeePercentage
        }
    }

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("QUAL É O PRODUTO QUE MAIS SAI?")
                    .microEyebrow()
                TextField("Ex: Home Spray Lavanda 250ml", text: $machine.productName)
                    .atelierField()
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("TIPO DO PRODUTO")
                    .microEyebrow()
                AtelierDropdown(
                    items: ProductType.allCases,
                    selection: Binding(
                        get: { machine.productType },
                        set: { machine.changeProductType($0) }
                    ),
                    title: { $0.displayName }
                )
            }

            GentleNoteLine(
                glyph: .botanicalLeaf,
                message: "Não precisa preencher tudo com perfeição — valores aproximados já revelam quanto custa produzir.",
                tint: AtelierTheme.inkSecondary,
                background: AtelierTheme.surfaceSubtle
            )
        }
    }

    private var ingredientsStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                VStack(spacing: 8) {
                    ForEach($machine.draftIngredients) { $item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Toggle("", isOn: $item.isIncluded)
                                    .labelsHidden()
                                    .toggleStyle(.checkbox)

                                TextField("Nome do insumo", text: $item.name)
                                    .textFieldStyle(.roundedBorder)
                                    .disabled(!item.isIncluded)

                                Spacer()

                                if item.isIncluded {
                                    Text("Custo no item: **\(AtelierFormat.brl(item.costPerProduct))**")
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.accent)
                                }
                            }

                            if item.isIncluded {
                                HStack(spacing: 10) {
                                    Text("Vai no produto:")
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)
                                    TextField("0", value: $item.usagePerProduct, format: .number)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 60)
                                    Text(item.baseUnit.shortLabel)
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)

                                    Spacer()

                                    Text("Você compra:")
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)
                                    TextField("1", value: $item.packQuantity, format: .number)
                                        .atelierField()
                                        .frame(width: 55)
                                    AtelierDropdown(
                                        items: PurchasePackUnit.compatiblePackUnits(for: item.baseUnit),
                                        selection: $item.packUnit,
                                        title: { $0.displayName },
                                        maxWidth: 145
                                    )

                                    Text("por R$")
                                        .font(.caption)
                                    TextField("0", value: $item.packTotalPrice, format: .number)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 65)
                                }
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(item.isIncluded ? AtelierTheme.surface : AtelierTheme.surfaceSubtle))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(AtelierTheme.hairline, lineWidth: 0.8))
                    }
                }
            }
            .frame(maxHeight: 280)

            HStack {
                Text("Custo parcial estimado (com \(AtelierFormat.percent(machine.wastePercentage)) perda):")
                    .font(.caption)
                    .foregroundStyle(AtelierTheme.inkSecondary)
                Spacer()
                Text(AtelierFormat.brl(machine.costBreakdown.totalUnitCost))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AtelierTheme.inkPrimary)
            }
        }
    }

    private var revealStep: some View {
        let cost = machine.costBreakdown
        let pricing = machine.pricingBreakdown

        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 24) {
                QuietNumberBlock(
                    eyebrow: "CUSTO REAL",
                    value: AtelierFormat.brl(cost.totalUnitCost)
                )
                QuietNumberBlock(
                    eyebrow: machine.currentSellingPrice == nil ? "PREÇO SUGERIDO" : "NO SEU PREÇO",
                    value: AtelierFormat.brl(pricing.effectiveSalePrice),
                    valueColor: AtelierTheme.accent
                )
                QuietNumberBlock(
                    eyebrow: "LUCRO / UN.",
                    value: AtelierFormat.brl(pricing.netProfit),
                    valueColor: pricing.isBelowCost ? AtelierTheme.gentleWarm : AtelierTheme.positive
                )
            }
            .quietCard(padding: 18)

            HStack(spacing: 10) {
                marginButton("Suave (45%)", 45)
                marginButton("Equilibrada (55%)", 55)
                marginButton("Boutique (65%)", 65)
                Spacer()
                TextField("Você vende por quanto hoje? (R$)", text: $currentSellingPriceText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 215)
                    .onChange(of: currentSellingPriceText) { _, val in
                        let parsed = Double(val.replacingOccurrences(of: ",", with: "."))
                        machine.currentSellingPrice = (parsed ?? 0) > 0 ? parsed : nil
                    }
            }

            if pricing.isBelowCost {
                GentleNoteLine(
                    glyph: .tag,
                    message: "Nesse valor está abaixo do custo real (\(AtelierFormat.brl(cost.totalUnitCost))). Sugerimos pelo menos \(AtelierFormat.brl(pricing.suggestedRetailPrice)).",
                    tint: AtelierTheme.gentleWarm,
                    background: AtelierTheme.gentleWarmTint
                )
            }

            ProductPhotoControl(imageData: $imageData, previewSize: 56)
        }
    }

    private var doneStep: some View {
        GentleNoteLine(
            glyph: .sparkle,
            message: "\(machine.productName) e \(machine.includedIngredients.count) insumo(s) foram cadastrados. Você já pode simular combinações ou registrar sua próxima venda.",
            tint: AtelierTheme.positive,
            background: AtelierTheme.positiveTint
        )
    }

    private func marginButton(_ label: String, _ margin: Double) -> some View {
        let selected = abs(machine.targetMarginPercentage - margin) < 0.5 && machine.currentSellingPrice == nil
        return Button(label) {
            currentSellingPriceText = ""
            machine.currentSellingPrice = nil
            machine.targetMarginPercentage = margin
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .foregroundStyle(selected ? .white : AtelierTheme.inkPrimary)
        .background(RoundedRectangle(cornerRadius: 8).fill(selected ? AtelierTheme.accent : AtelierTheme.surface))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(selected ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: 0.8))
        .buttonStyle(.plain)
    }

    private func advanceOnboarding() {
        if machine.step == .revealPrice {
            persistFirstProduct()
        }
        machine.next()
    }

    private func persistFirstProduct() {
        let now = Date()
        let formula = ProductFormula(
            name: machine.productName.trimmingCharacters(in: .whitespacesAndNewlines),
            productType: machine.productType,
            volumeLabel: machine.volumeLabel,
            wastePercentage: machine.wastePercentage,
            targetMarginPercentage: machine.targetMarginPercentage,
            notes: "Cadastrado no guia inicial da Lavoratto",
            imageData: imageData
        )
        context.insert(formula)

        var formulaItems: [FormulaItem] = []
        for draft in machine.includedIngredients {
            let baseQty = draft.baseQuantityInPack
            let unitCost = draft.computedUnitCost
            let ingredient = Ingredient(
                name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
                category: draft.category,
                unit: draft.baseUnit,
                stockQuantity: baseQty,
                minimumStock: draft.baseUnit == .unit ? 5 : 50,
                averageUnitCost: unitCost,
                lastPurchasedAt: now
            )
            context.insert(ingredient)

            let purchase = PurchaseRecord(
                ingredientId: ingredient.id,
                ingredientName: ingredient.name,
                category: ingredient.category,
                packQuantity: draft.packQuantity,
                packUnit: draft.packUnit,
                baseQuantityAdded: baseQty,
                totalCost: max(0, draft.packTotalPrice),
                unitCostInBase: unitCost,
                purchasedAt: now,
                isNoveltySpend: false
            )
            context.insert(purchase)

            formulaItems.append(
                FormulaItem(
                    ingredientId: ingredient.id,
                    ingredientName: ingredient.name,
                    slotRole: draft.slotRole,
                    quantity: draft.usagePerProduct,
                    formula: formula
                )
            )
        }
        formula.items = formulaItems
        try? context.save()
        createdFormula = formula
    }
}
