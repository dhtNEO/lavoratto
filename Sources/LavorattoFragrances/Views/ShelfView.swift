import LavorattoCore
import SwiftData
import SwiftUI

struct ShelfView: View {
    @Environment(\.modelContext) private var context

    let ingredients: [Ingredient]
    let formulas: [ProductFormula]
    let readyStock: [ReadyStockItem]
    let collections: [ProductCollection]
    let purchases: [PurchaseRecord]
    let orders: [OrderRecord]
    let expenses: [ExpenseRecord]
    let settings: SettingsSnapshot

    enum ShelfFilter: String, CaseIterable, Identifiable {
        case all = "Insumos"
        case stagnant = "Parados"
        case readyStock = "Pronta-Entrega"
        var id: String { rawValue }
    }

    @State private var selectedFilter: ShelfFilter = .all
    @State private var searchText: String = ""
    @State private var inspectedIngredient: Ingredient?
    @State private var showPurchaseWizard = false
    @State private var purchaseTargetIngredient: Ingredient?
    @State private var sampleTargetIngredient: Ingredient?
    @State private var showCraftIdeasSheet = false
    @State private var saleTargetReadyItem: ReadyStockItem?
    @State private var saleTargetKind: OrderKind = .readyStock
    @State private var toastMessage: String?

    private var ingredientSnapshots: [IngredientSnapshot] { ingredients.map { $0.snapshot() } }
    private var readySnapshots: [ReadyStockSnapshot] { readyStock.map { $0.snapshot() } }

    private var summary: ShelfSummary {
        ShelfAdvisor.shelfSummary(
            ingredients: ingredientSnapshots,
            readyStock: readySnapshots,
            warningDays: settings.stagnantWarningDays,
            criticalDays: settings.stagnantCriticalDays,
            championUsageThreshold: settings.championUsageThreshold
        )
    }

    private var craftIdeas: [CraftIdea] {
        ShelfAdvisor.generateCraftIdeas(
            formulas: formulas.map { $0.snapshot() },
            ingredients: ingredientSnapshots,
            paymentFeePercentage: settings.defaultPaymentFeePercentage,
            warningDays: settings.stagnantWarningDays,
            criticalDays: settings.stagnantCriticalDays,
            championUsageThreshold: settings.championUsageThreshold
        )
    }

    private var displayedIngredients: [Ingredient] {
        ingredients.filter { item in
            let matchesSearch = searchText.isEmpty || item.name.localizedCaseInsensitiveContains(searchText)
            if selectedFilter == .stagnant {
                let status = ShelfAdvisor.shelfStatus(
                    for: item.snapshot(),
                    warningDays: settings.stagnantWarningDays,
                    criticalDays: settings.stagnantCriticalDays,
                    championUsageThreshold: settings.championUsageThreshold
                )
                return matchesSearch && (status.isStagnant || status == .unusedNew)
            }
            return matchesSearch
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Prateleira")
                            .font(AtelierTheme.editorialDisplay(28))
                            .foregroundStyle(AtelierTheme.inkPrimary)
                        Text("\(AtelierFormat.brl(summary.totalMoneyOnShelf)) guardados em insumos e pronta-entrega · \(AtelierFormat.brl(summary.totalStagnantMoney)) parados há mais de \(settings.stagnantWarningDays) dias.")
                            .font(.subheadline)
                            .foregroundStyle(AtelierTheme.inkSecondary)
                    }
                    Spacer()

                    if !craftIdeas.isEmpty {
                        Button("O que dá pra fazer?") {
                            showCraftIdeasSheet = true
                        }
                        .buttonStyle(AtelierQuietButtonStyle())
                    }

                    Button {
                        purchaseTargetIngredient = nil
                        showPurchaseWizard = true
                    } label: {
                        Label("Anotar Compra", systemImage: "plus")
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                }

                if let toastMessage {
                    GentleNoteLine(
                        glyph: .sparkle,
                        message: toastMessage,
                        tint: AtelierTheme.positive,
                        background: AtelierTheme.positiveTint
                    )
                }

                HStack(spacing: 20) {
                    QuietUnderlineTabBar(tabs: ShelfFilter.allCases, selection: $selectedFilter)
                    if selectedFilter != .readyStock {
                        TextField("Buscar insumo...", text: $searchText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 220)
                    }
                }

                if selectedFilter == .readyStock {
                    readyStockSection
                } else {
                    ingredientsListSection
                }
            }
            .frame(maxWidth: 860, alignment: .leading)
            .padding(.horizontal, 36)
            .padding(.vertical, 30)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Prateleira")
        .sheet(item: $inspectedIngredient) { item in
            IngredientDetailSheet(
                ingredient: item,
                allIngredients: ingredientSnapshots,
                settings: settings,
                onSampleOrGift: {
                    inspectedIngredient = nil
                    sampleTargetIngredient = item
                },
                onBuyMore: {
                    inspectedIngredient = nil
                    purchaseTargetIngredient = item
                    showPurchaseWizard = true
                }
            )
        }
        .sheet(item: $sampleTargetIngredient) { item in
            SampleUsageSheet(ingredient: item) { msg in
                toastMessage = msg
            }
        }
        .sheet(isPresented: $showPurchaseWizard) {
            PurchaseWizardSheet(
                ingredients: ingredients,
                collections: collections,
                purchases: purchases,
                orders: orders,
                expenses: expenses,
                settings: settings,
                preselectedIngredient: purchaseTargetIngredient
            )
        }
        .sheet(isPresented: $showCraftIdeasSheet) {
            CraftIdeasSheet(
                ideas: craftIdeas,
                formulas: formulas,
                ingredients: ingredients
            ) { msg in
                toastMessage = msg
            }
        }
        .sheet(item: $saleTargetReadyItem) { ready in
            SaleWizardSheet(
                formulas: formulas,
                ingredients: ingredients,
                readyStock: readyStock,
                collections: collections,
                settings: settings,
                initialSource: saleTargetKind,
                preselectedReadyItemId: ready.id
            )
        }
    }

    @ViewBuilder
    private var ingredientsListSection: some View {
        if displayedIngredients.isEmpty {
            QuietEmptyState(
                glyph: .shelf,
                title: selectedFilter == .stagnant ? "Nenhum item parado por aqui" : "Sua prateleira está vazia",
                message: selectedFilter == .stagnant
                    ? "Ótima notícia: seus insumos estão girando bem."
                    : "Anote sua primeira compra para começar a controlar seus insumos.",
                actionTitle: "Anotar Compra"
            ) {
                purchaseTargetIngredient = nil
                showPurchaseWizard = true
            }
        } else {
            VStack(spacing: 0) {
                ForEach(displayedIngredients) { item in
                    let snap = item.snapshot()
                    let status = ShelfAdvisor.shelfStatus(
                        for: snap,
                        warningDays: settings.stagnantWarningDays,
                        criticalDays: settings.stagnantCriticalDays,
                        championUsageThreshold: settings.championUsageThreshold
                    )
                    let idleDays = snap.daysSinceLastActivity()

                    Button {
                        inspectedIngredient = item
                    } label: {
                        HStack(spacing: 14) {
                            AtelierIcon(glyph(for: item.category), size: 18, color: AtelierTheme.accent)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(AtelierTheme.accentTint))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AtelierTheme.inkPrimary)
                                Text(item.category.displayName)
                                    .font(.caption)
                                    .foregroundStyle(AtelierTheme.inkSecondary)
                            }

                            Spacer()

                            if status.isStagnant {
                                Text("Parado há \(idleDays)d")
                                    .font(.caption)
                                    .foregroundStyle(AtelierTheme.gentleWarm)
                            } else if status == .lowStock {
                                Text("Acabando")
                                    .font(.caption)
                                    .foregroundStyle(AtelierTheme.gentleWarm)
                            } else if status == .champion {
                                Text("Campeão")
                                    .font(.caption)
                                    .foregroundStyle(AtelierTheme.positive)
                            }

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(AtelierFormat.quantity(item.stockQuantity, unit: item.unit))
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AtelierTheme.inkPrimary)
                                Text(AtelierFormat.brl(item.stockValue))
                                    .font(.caption)
                                    .foregroundStyle(AtelierTheme.inkSecondary)
                            }
                            .frame(width: 110, alignment: .trailing)

                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(AtelierTheme.inkMuted)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if item.id != displayedIngredients.last?.id {
                        Divider().overlay(AtelierTheme.hairline)
                    }
                }
            }
            .quietCard(padding: 4)
        }
    }

    @ViewBuilder
    private var readyStockSection: some View {
        let items = readyStock.filter { $0.quantityAvailable > 0 }.sorted { $0.producedAt < $1.producedAt }
        if items.isEmpty {
            QuietEmptyState(
                glyph: .giftBox,
                title: "Nada parado na pronta-entrega",
                message: "Quando você produzir peças extras ou montar ideias da prateleira, elas aparecem aqui."
            )
        } else {
            VStack(spacing: 0) {
                ForEach(items) { item in
                    let age = item.snapshot().ageDays()
                    let clearance = PricingEngine.clearancePricing(
                        unitCost: item.unitCost,
                        paymentFeePercentage: settings.defaultPaymentFeePercentage
                    )

                    let inheritedPhoto = item.formulaId.flatMap { fid in
                        formulas.first(where: { $0.id == fid })?.imageData
                    }

                    HStack(spacing: 14) {
                        ProductPhotoThumb(
                            imageData: inheritedPhoto,
                            fallbackGlyph: .giftBox,
                            size: 38,
                            cornerRadius: 8,
                            glyphColor: AtelierTheme.champagne,
                            showBackgroundForGlyph: true
                        )

                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(item.quantityAvailable)x \(item.productName)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AtelierTheme.inkPrimary)
                            Text("Custo \(AtelierFormat.brl(item.unitCost)) · Mín. sem prejuízo \(AtelierFormat.brl(clearance.minimumBreakEvenPrice)) · \(AtelierFormat.relativeDays(age))")
                                .font(.caption)
                                .foregroundStyle(AtelierTheme.inkSecondary)
                        }

                        Spacer()

                        Button("Vender") {
                            saleTargetKind = .readyStock
                            saleTargetReadyItem = item
                        }
                        .buttonStyle(AtelierQuietButtonStyle())

                        Button("Desapegar") {
                            saleTargetKind = .clearance
                            saleTargetReadyItem = item
                        }
                        .buttonStyle(AtelierPrimaryButtonStyle(tint: AtelierTheme.champagne))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)

                    if item.id != items.last?.id {
                        Divider().overlay(AtelierTheme.hairline)
                    }
                }
            }
            .quietCard(padding: 4)
        }
    }

    private func glyph(for category: IngredientCategory) -> AtelierGlyph {
        switch category {
        case .essence: return .essenceDrop
        case .baseLiquid: return .homeSpray
        case .bottle, .capValve: return .flacon
        case .boxPackaging: return .giftBox
        case .labelRibbon: return .tag
        case .other: return .shelf
        }
    }
}

struct IngredientDetailSheet: View {
    @Environment(\.dismiss) private var dismiss

    let ingredient: Ingredient
    let allIngredients: [IngredientSnapshot]
    let settings: SettingsSnapshot
    let onSampleOrGift: () -> Void
    let onBuyMore: () -> Void

    @State private var smallQty: Double = 50
    @State private var smallPrice: Double = 350
    @State private var bulkQty: Double = 200
    @State private var bulkPrice: Double = 1000
    @State private var usagePerProduct: Double = 1
    @State private var monthlyProducts: Double = 15

    var body: some View {
        let snap = ingredient.snapshot()
        let status = ShelfAdvisor.shelfStatus(
            for: snap,
            warningDays: settings.stagnantWarningDays,
            criticalDays: settings.stagnantCriticalDays,
            championUsageThreshold: settings.championUsageThreshold
        )
        let sim = VolumeSimulator.simulate(
            smallQty: smallQty,
            smallTotalPrice: smallPrice,
            bulkQty: bulkQty,
            bulkTotalPrice: bulkPrice,
            usagePerProduct: usagePerProduct,
            estimatedMonthlyProducts: monthlyProducts
        )

        GuidedStepContainer(
            eyebrow: ingredient.category.displayName.uppercased(),
            title: ingredient.name,
            subtitle: "Último movimento \(AtelierFormat.relativeDays(snap.daysSinceLastActivity())) · \(ingredient.usageCount) uso(s)",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 24) {
                    QuietNumberBlock(
                        eyebrow: "EM ESTOQUE",
                        value: AtelierFormat.quantity(ingredient.stockQuantity, unit: ingredient.unit)
                    )
                    QuietNumberBlock(
                        eyebrow: "CUSTO MÉDIO",
                        value: AtelierFormat.unitCost(ingredient.averageUnitCost, unit: ingredient.unit)
                    )
                    QuietNumberBlock(
                        eyebrow: "PARADO AQUI",
                        value: AtelierFormat.brl(ingredient.stockValue)
                    )
                }
                .quietCard(padding: 18)

                if status == .champion {
                    GentleNoteLine(
                        glyph: .sparkle,
                        message: "Item campeão! Esse insumo gira rápido — vale avaliar compra em maior quantidade.",
                        tint: AtelierTheme.positive,
                        background: AtelierTheme.positiveTint
                    )
                } else if status.isStagnant {
                    GentleNoteLine(
                        glyph: .botanicalLeaf,
                        message: "Está parado há \(snap.daysSinceLastActivity()) dias. Evite comprar parecido antes de usar o que já tem.",
                        tint: AtelierTheme.gentleWarm,
                        background: AtelierTheme.gentleWarmTint
                    )
                }

                DisclosureGroup("Compensa comprar em maior quantidade?") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Pacote pequeno:")
                            TextField("Qtd", value: $smallQty, format: .number).frame(width: 65).textFieldStyle(.roundedBorder)
                            Text("R$")
                            TextField("Valor", value: $smallPrice, format: .number).frame(width: 75).textFieldStyle(.roundedBorder)
                        }
                        HStack {
                            Text("Pacote maior:   ")
                            TextField("Qtd", value: $bulkQty, format: .number).frame(width: 65).textFieldStyle(.roundedBorder)
                            Text("R$")
                            TextField("Valor", value: $bulkPrice, format: .number).frame(width: 75).textFieldStyle(.roundedBorder)
                        }
                        HStack {
                            Text("Uso por produto:")
                            TextField("1", value: $usagePerProduct, format: .number).frame(width: 55).textFieldStyle(.roundedBorder)
                            Text("Vendas/mês:")
                            TextField("15", value: $monthlyProducts, format: .number).frame(width: 55).textFieldStyle(.roundedBorder)
                        }
                        Text("**\(sim.verdict.title)** — \(sim.explanation)")
                            .font(.caption)
                            .foregroundStyle(AtelierTheme.inkSecondary)
                    }
                    .font(.caption)
                    .padding(.top, 8)
                }
                .font(.subheadline)
                .foregroundStyle(AtelierTheme.inkSecondary)
            }
        } footer: {
            HStack {
                Button("Teste / Brinde") { onSampleOrGift() }
                    .buttonStyle(AtelierQuietButtonStyle())
                Spacer()
                Button("Fechar") { dismiss() }.buttonStyle(AtelierQuietButtonStyle())
                Button("Comprei mais") { onBuyMore() }.buttonStyle(AtelierPrimaryButtonStyle())
            }
        }
        .frame(width: 540)
        .onAppear {
            if ingredient.unit == .milliliter {
                smallQty = 100
                smallPrice = max(25, ingredient.averageUnitCost * 100)
                bulkQty = 500
                bulkPrice = smallPrice * 3.8
                usagePerProduct = 35
            } else {
                smallQty = 20
                smallPrice = max(40, ingredient.averageUnitCost * 20)
                bulkQty = 100
                bulkPrice = smallPrice * 3.7
                usagePerProduct = 1
            }
        }
    }
}

struct CraftIdeasSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let ideas: [CraftIdea]
    let formulas: [ProductFormula]
    let ingredients: [Ingredient]
    let onProduced: (String) -> Void

    var body: some View {
        GuidedStepContainer(
            eyebrow: "IDEIAS SEM GASTAR NADA NOVO",
            title: "O que dá pra fazer hoje?",
            subtitle: "Cruzei suas fórmulas com as essências e caixas que já moram na prateleira.",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(ideas.prefix(5)) { idea in
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(idea.formulaName) · \(idea.essenceName)")
                                    .font(AtelierTheme.editorialSubtitle(16))
                                    .foregroundStyle(AtelierTheme.inkPrimary)
                                Text(idea.friendlyPitch)
                                    .font(.caption)
                                    .foregroundStyle(AtelierTheme.inkSecondary)
                                Text("Sugestão: \(AtelierFormat.brl(idea.suggestedUnitPrice))/un. · Lucro em 2 un.: \(AtelierFormat.brl((idea.suggestedUnitPrice - idea.unitCost) * 2))")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(AtelierTheme.positive)
                            }
                            Spacer()
                            Button("Montar 2 un.") {
                                produce(idea)
                            }
                            .buttonStyle(AtelierQuietButtonStyle())
                        }
                        .quietCard(padding: 14)
                    }
                }
            }
            .frame(maxHeight: 320)
        } footer: {
            HStack {
                Spacer()
                Button("Fechar") { dismiss() }.buttonStyle(AtelierPrimaryButtonStyle())
            }
        }
        .frame(width: 580)
    }

    private func produce(_ idea: CraftIdea) {
        guard let formula = formulas.first(where: { $0.id == idea.formulaId }) else { return }
        let qty = min(2, idea.maxBuildableUnits)
        let slices: [IngredientUsageSlice] = formula.items.map { item in
            if item.slotRole == .essence, let essId = idea.essenceIngredientId {
                return IngredientUsageSlice(ingredientId: essId, ingredientName: idea.essenceName, quantityPerUnit: item.quantity)
            }
            return IngredientUsageSlice(ingredientId: item.ingredientId, ingredientName: item.ingredientName, quantityPerUnit: item.quantity)
        }
        AtelierStoreActions.produceReadyStock(
            context: context,
            productName: "\(formula.name) — \(idea.essenceName)",
            customizationSummary: "Resgatado da prateleira",
            productType: formula.productType,
            formulaId: formula.id,
            collectionId: nil,
            quantity: qty,
            unitCost: idea.unitCost,
            regularSalePrice: idea.suggestedUnitPrice,
            usageSlices: slices,
            allIngredients: ingredients
        )
        onProduced("\(qty) un. de \(formula.name) (\(idea.essenceName)) montadas para Pronta-Entrega.")
        dismiss()
    }
}
