import AppKit
import LavorattoCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct ProductsView: View {
    @Environment(\.modelContext) private var context

    let formulas: [ProductFormula]
    let ingredients: [Ingredient]
    let collections: [ProductCollection]
    let readyStock: [ReadyStockItem]
    let orders: [OrderRecord]
    let purchases: [PurchaseRecord]
    let settings: SettingsSnapshot

    enum CatalogTab: String, CaseIterable, Identifiable {
        case products = "Produtos"
        case collections = "Coleções"
        var id: String { rawValue }
    }

    @State private var selectedTab: CatalogTab = .products
    @State private var selectedFormulaID: UUID?
    @State private var slotOverrides: [FormulaSlotRole: UUID] = [:]
    @State private var wastePct: Double = 4.0
    @State private var marginPct: Double = 55.0
    @State private var feePct: Double = 4.0
    @State private var customSalePriceText: String = ""
    @State private var useCustomPrice: Bool = false

    @State private var showFormulaWizard = false
    @State private var showKitWizard = false
    @State private var editingFormula: ProductFormula?
    @State private var showSaleWizard = false
    @State private var showProduceReadySheet = false
    @State private var showCollectionEditor = false
    @State private var editingCollection: ProductCollection?
    @State private var showDetailPhotoImporter = false
    @State private var isDetailPhotoDropTargeted = false
    @State private var isDetailPhotoHovered = false
    @State private var toastMessage: String?

    private var activeFormula: ProductFormula? {
        if let selectedFormulaID, let found = formulas.first(where: { $0.id == selectedFormulaID }) {
            return found
        }
        return formulas.first
    }

    private var ingredientById: [UUID: Ingredient] {
        Dictionary(ingredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Quiet Editorial Header
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Produtos & Coleções")
                        .font(AtelierTheme.editorialDisplay(28))
                        .foregroundStyle(AtelierTheme.inkPrimary)
                    Text("Monte uma base uma vez e troque a essência, o frasco ou a caixa na hora.")
                        .font(.subheadline)
                        .foregroundStyle(AtelierTheme.inkSecondary)
                }
                Spacer()
                if selectedTab == .products {
                    HStack(spacing: 10) {
                        Button("Montar Kit") {
                            showKitWizard = true
                        }
                        .buttonStyle(AtelierQuietButtonStyle())

                        Button {
                            editingFormula = nil
                            showFormulaWizard = true
                        } label: {
                            Label("Novo Produto", systemImage: "plus")
                        }
                        .buttonStyle(AtelierPrimaryButtonStyle())
                    }
                } else {
                    Button {
                        editingCollection = nil
                        showCollectionEditor = true
                    } label: {
                        Label("Nova Coleção", systemImage: "plus")
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                }
            }
            .padding(.horizontal, 36)
            .padding(.top, 30)
            .padding(.bottom, 18)

            QuietUnderlineTabBar(tabs: CatalogTab.allCases, selection: $selectedTab)
                .padding(.horizontal, 36)

            if selectedTab == .products {
                productsSplitContent
            } else {
                collectionsGalleryContent
            }
        }
        .navigationTitle("Produtos")
        .onAppear { syncDefaults() }
        .onChange(of: selectedFormulaID) { _, _ in syncDefaults() }
        .sheet(isPresented: $showFormulaWizard) {
            FormulaWizardSheet(
                editingFormula: editingFormula,
                ingredients: ingredients,
                settings: settings
            ) { saved in
                selectedFormulaID = saved.id
                syncDefaults()
            }
        }
        .sheet(isPresented: $showKitWizard) {
            KitWizardSheet(
                formulas: formulas,
                ingredients: ingredients,
                settings: settings
            ) { savedKit in
                selectedFormulaID = savedKit.id
                syncDefaults()
            }
        }
        .sheet(isPresented: $showSaleWizard) {
            if let formula = activeFormula {
                SaleWizardSheet(
                    formulas: formulas,
                    ingredients: ingredients,
                    readyStock: readyStock,
                    collections: collections,
                    settings: settings,
                    initialSource: .madeToOrder,
                    preselectedFormulaId: formula.id,
                    preselectedOverrides: slotOverrides
                )
            }
        }
        .sheet(isPresented: $showProduceReadySheet) {
            if let formula = activeFormula {
                ProduceReadyStockSheet(
                    formula: formula,
                    customizationSummary: customizationSummary(for: formula),
                    unitCost: currentCost(for: formula).totalUnitCost,
                    suggestedPrice: currentPricing(for: formula).effectiveSalePrice,
                    usageSlices: currentUsageSlices(for: formula),
                    ingredients: ingredients,
                    collections: collections
                ) { qty in
                    toastMessage = "\(qty) un. adicionadas à Pronta-Entrega."
                }
            }
        }
        .sheet(isPresented: $showCollectionEditor) {
            CollectionEditorSheet(collection: editingCollection)
        }
    }

    @ViewBuilder
    private var productsSplitContent: some View {
        if formulas.isEmpty {
            QuietEmptyState(
                glyph: .flacon,
                title: "Nenhum produto ainda",
                message: "Crie sua primeira receita de perfume ou home spray para descobrir quanto custa e por quanto vender.",
                actionTitle: "Criar primeiro produto"
            ) {
                editingFormula = nil
                showFormulaWizard = true
            }
            .padding(36)
        } else {
            HSplitView {
                // Quiet Borderless Left List
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(formulas) { formula in
                            let cost = PricingEngine.calculateFormulaCost(
                                items: formula.items.map { (ingredientById[$0.ingredientId]?.averageUnitCost ?? 0, $0.quantity) },
                                wastePercentage: formula.wastePercentage
                            ).totalUnitCost
                            let price = PricingEngine.calculatePricing(
                                unitCost: cost,
                                targetMarginPercentage: formula.targetMarginPercentage,
                                paymentFeePercentage: settings.defaultPaymentFeePercentage
                            ).suggestedRetailPrice
                            let isSelected = activeFormula?.id == formula.id

                            Button {
                                selectedFormulaID = formula.id
                            } label: {
                                HStack(spacing: 12) {
                                    ProductPhotoThumb(
                                        imageData: formula.imageData,
                                        fallbackGlyph: glyph(for: formula.productType),
                                        size: 42,
                                        cornerRadius: 10,
                                        glyphColor: isSelected ? AtelierTheme.accent : AtelierTheme.inkSecondary
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(formula.name)
                                            .font(AtelierTheme.editorialSubtitle(15))
                                            .foregroundStyle(AtelierTheme.inkPrimary)
                                            .lineLimit(1)
                                        Text("Custo \(AtelierFormat.brl(cost)) · Venda \(AtelierFormat.brl(price))")
                                            .font(AtelierTheme.bodyFont(11.5))
                                            .foregroundStyle(AtelierTheme.inkSecondary)
                                    }
                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(isSelected ? AtelierTheme.surfaceSolid : Color.clear)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(isSelected ? AtelierTheme.accent.opacity(0.45) : Color.clear, lineWidth: 0.9)
                                )
                                .shadow(color: isSelected ? AtelierTheme.warmShadow : .clear, radius: 8, x: 0, y: 3)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                }
                .frame(minWidth: 250, idealWidth: 270, maxWidth: 320)
                .background(AtelierTheme.sidebar.opacity(0.45))

                // Spacious Editorial Detail
                if let formula = activeFormula {
                    let cost = currentCost(for: formula)
                    let pricing = currentPricing(for: formula)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            HStack(alignment: .top, spacing: 20) {
                                let detailImage: NSImage? = {
                                    if let data = formula.imageData, let custom = NSImage(data: data) {
                                        return custom
                                    }
                                    return AtelierResources.defaultArtwork(for: formula.productType)
                                }()

                                if let detailImage {
                                    Button {
                                        showDetailPhotoImporter = true
                                    } label: {
                                        ZStack {
                                            Image(nsImage: detailImage)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 96, height: 96)
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                            if isDetailPhotoHovered {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(Color.black.opacity(0.40))
                                                    .frame(width: 96, height: 96)
                                                VStack(spacing: 3) {
                                                    Image(systemName: "photo")
                                                        .font(.system(size: 15, weight: .medium))
                                                    Text(formula.imageData == nil ? "Sua foto" : "Trocar foto")
                                                        .font(AtelierTheme.bodyFont(11, weight: .semibold))
                                                }
                                                .foregroundStyle(Color.white)
                                            }
                                        }
                                        .padding(5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                                .fill(AtelierTheme.surfaceSolid)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                                .strokeBorder(isDetailPhotoDropTargeted ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: isDetailPhotoDropTargeted ? 1.5 : 0.8)
                                        )
                                        .shadow(color: AtelierTheme.warmShadow, radius: 10, x: 0, y: 4)
                                        .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .onHover { isDetailPhotoHovered = $0 }
                                    .help("Clique na foto para escolher ou trocar")
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(formula.productType.displayName)
                                        .microEyebrow()
                                    Text(formula.name)
                                        .font(AtelierTheme.editorialDisplay(28))
                                        .foregroundStyle(AtelierTheme.inkPrimary)

                                    HStack(spacing: 12) {
                                        Button(formula.imageData == nil ? "Adicionar foto" : "Trocar foto") {
                                            showDetailPhotoImporter = true
                                        }
                                        .buttonStyle(.plain)
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)

                                        Button("Colar ⌘V") {
                                            if let pasted = AtelierImageProcessor.pasteImageDataFromClipboard() {
                                                formula.imageData = pasted
                                                try? context.save()
                                                toastMessage = "Foto colada no produto."
                                            }
                                        }
                                        .buttonStyle(.plain)
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)
                                        .keyboardShortcut("v", modifiers: .command)

                                        if formula.imageData != nil {
                                            Button("Remover foto") {
                                                formula.imageData = nil
                                                try? context.save()
                                            }
                                            .buttonStyle(.plain)
                                            .font(.caption)
                                            .foregroundStyle(AtelierTheme.gentleWarm)
                                        }
                                    }
                                    .padding(.top, 2)
                                }

                                Spacer()
                                Button("Editar receita") {
                                    editingFormula = formula
                                    showFormulaWizard = true
                                }
                                .buttonStyle(AtelierQuietButtonStyle())
                            }
                            .onDrop(of: [.image, .fileURL], isTargeted: $isDetailPhotoDropTargeted) { providers in
                                AtelierImageProcessor.loadDroppedImage(from: providers) { compressed in
                                    if let compressed {
                                        formula.imageData = compressed
                                        try? context.save()
                                        toastMessage = "Foto salva no produto."
                                    }
                                }
                            }
                            .fileImporter(isPresented: $showDetailPhotoImporter, allowedContentTypes: [.image]) { result in
                                if case .success(let url) = result {
                                    let accessed = url.startAccessingSecurityScopedResource()
                                    defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                                    if let raw = try? Data(contentsOf: url),
                                       let compressed = AtelierImageProcessor.compress(data: raw) {
                                        formula.imageData = compressed
                                        try? context.save()
                                        toastMessage = "Foto salva no produto."
                                    }
                                }
                            }

                            if let toastMessage {
                                GentleNoteLine(
                                    glyph: .sparkle,
                                    message: toastMessage,
                                    tint: AtelierTheme.positive,
                                    background: AtelierTheme.positiveTint
                                )
                            }

                            // 3 Hero Numbers
                            HStack(spacing: 24) {
                                QuietNumberBlock(
                                    eyebrow: "CUSTO REAL",
                                    value: AtelierFormat.brl(cost.totalUnitCost),
                                    detail: "Com \(AtelierFormat.percent(wastePct)) de perda"
                                )
                                Divider().frame(height: 52).overlay(AtelierTheme.hairline)
                                QuietNumberBlock(
                                    eyebrow: useCustomPrice ? "SEU PREÇO" : "PREÇO SUGERIDO",
                                    value: AtelierFormat.brl(pricing.effectiveSalePrice),
                                    detail: "Atacado: \(AtelierFormat.brl(pricing.suggestedWholesalePrice))",
                                    valueColor: AtelierTheme.accent
                                )
                                Divider().frame(height: 52).overlay(AtelierTheme.hairline)
                                QuietNumberBlock(
                                    eyebrow: "LUCRO POR UN.",
                                    value: AtelierFormat.brl(pricing.netProfit),
                                    detail: "Margem de \(AtelierFormat.percent(pricing.netMarginPercentage))",
                                    valueColor: pricing.isBelowCost ? AtelierTheme.gentleWarm : AtelierTheme.positive
                                )
                            }
                            .quietCard(padding: 22)

                            BotanicalDivider()

                            // Mix & Match Modular Swapper
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("TROCAR COMBINAÇÃO (MIX & MATCH)")
                                        .microEyebrow()
                                    Spacer()
                                    if !slotOverrides.isEmpty {
                                        Button("Voltar ao padrão") {
                                            slotOverrides.removeAll()
                                        }
                                        .buttonStyle(.plain)
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.accent)
                                    }
                                }

                                VStack(spacing: 0) {
                                    let sortedItems = formula.items.sorted { $0.slotRole.rawValue < $1.slotRole.rawValue }
                                    ForEach(sortedItems) { item in
                                        let chosen = resolvedIngredient(for: item)
                                        let lineCost = (chosen?.averageUnitCost ?? 0) * item.quantity

                                        HStack(spacing: 14) {
                                            Text(item.slotRole.displayName)
                                                .font(.caption)
                                                .foregroundStyle(AtelierTheme.inkSecondary)
                                                .frame(width: 130, alignment: .leading)

                                            if item.slotRole.isModularSwappable {
                                                let options = candidateIngredients(for: item)
                                                if let currentIng = resolvedIngredient(for: item) ?? options.first {
                                                    AtelierDropdown(
                                                        items: options,
                                                        selection: Binding(
                                                            get: { resolvedIngredient(for: item) ?? currentIng },
                                                            set: { slotOverrides[item.slotRole] = $0.id }
                                                        ),
                                                        title: { $0.name },
                                                        maxWidth: 280
                                                    )
                                                }
                                            } else {
                                                Text(chosen?.name ?? item.ingredientName)
                                                    .font(.subheadline)
                                                    .foregroundStyle(AtelierTheme.inkPrimary)
                                            }

                                            Spacer()

                                            if let chosen {
                                                Text(AtelierFormat.quantity(item.quantity, unit: chosen.unit))
                                                    .font(.caption)
                                                    .foregroundStyle(AtelierTheme.inkMuted)
                                            }

                                            Text(AtelierFormat.brl(lineCost))
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(AtelierTheme.inkPrimary)
                                                .frame(width: 78, alignment: .trailing)
                                        }
                                        .padding(.vertical, 11)
                                        .padding(.horizontal, 16)

                                        if item.id != sortedItems.last?.id {
                                            Divider().overlay(AtelierTheme.hairline)
                                        }
                                    }
                                }
                                .quietCard(padding: 4)
                            }

                            // 2 Calm Primary Actions
                            HStack(spacing: 12) {
                                Button {
                                    copyWhatsAppQuote(formula: formula, pricing: pricing)
                                } label: {
                                    Text("Copiar orçamento pro WhatsApp")
                                }
                                .buttonStyle(AtelierQuietButtonStyle())

                                Button {
                                    showSaleWizard = true
                                } label: {
                                    Text("Vender este produto")
                                }
                                .buttonStyle(AtelierPrimaryButtonStyle())

                                Spacer()
                            }

                            // Progressive Disclosure for Fine Tuning & Ready Stock
                            DisclosureGroup("Ajustes finos de margem, perda e pronta-entrega") {
                                VStack(alignment: .leading, spacing: 14) {
                                    HStack(spacing: 20) {
                                        VStack(alignment: .leading) {
                                            Text("Margem desejada: \(AtelierFormat.percent(marginPct))").font(.caption)
                                            Slider(value: $marginPct, in: 20...75, step: 1).tint(AtelierTheme.accent)
                                        }
                                        VStack(alignment: .leading) {
                                            Text("Perda na bancada: \(AtelierFormat.percent(wastePct))").font(.caption)
                                            Slider(value: $wastePct, in: 0...15, step: 0.5).tint(AtelierTheme.champagne)
                                        }
                                        VStack(alignment: .leading) {
                                            Text("Taxa cartão: \(AtelierFormat.percent(feePct))").font(.caption)
                                            Slider(value: $feePct, in: 0...18, step: 0.5).tint(AtelierTheme.positive)
                                        }
                                    }

                                    HStack(spacing: 12) {
                                        AtelierToggleRow(title: "Simular preço manual", isOn: $useCustomPrice)
                                            .frame(maxWidth: 230)
                                        if useCustomPrice {
                                            TextField("Ex: 118,00", text: $customSalePriceText)
                                                .atelierField()
                                                .frame(width: 110)
                                        }
                                        Spacer()
                                        Button("Produzir para Pronta-Entrega") {
                                            showProduceReadySheet = true
                                        }
                                        .buttonStyle(AtelierQuietButtonStyle())
                                    }
                                }
                                .padding(.top, 12)
                            }
                            .font(.subheadline)
                            .foregroundStyle(AtelierTheme.inkSecondary)
                            .quietCard(padding: 18)
                        }
                        .padding(36)
                        .frame(maxWidth: 780, alignment: .leading)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var collectionsGalleryContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if collections.isEmpty {
                    QuietEmptyState(
                        glyph: .giftBox,
                        title: "Nenhuma coleção criada",
                        message: "Comprou caixas ou rótulos para uma edição especial? Acompanhe quantas vendas pagam a ideia.",
                        actionTitle: "Criar coleção"
                    ) {
                        editingCollection = nil
                        showCollectionEditor = true
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 18), GridItem(.flexible(), spacing: 18)], spacing: 18) {
                        ForEach(collections) { col in
                            let progress = CollectionTracker.progress(
                                for: col.snapshot(),
                                orders: orders.map { $0.snapshot() },
                                purchases: purchases.map { $0.snapshot() },
                                readyStock: readyStock.map { $0.snapshot() }
                            )
                            let accent = AtelierTheme.color(fromHex: col.accentHex)

                            VStack(alignment: .leading, spacing: 0) {
                                // Lookbook Cover Banner (user photo or sunlit kit artwork)
                                let coverImage: NSImage? = {
                                    if let data = col.imageData, let custom = NSImage(data: data) {
                                        return custom
                                    }
                                    return AtelierResources.image(named: "art_kit") ?? AtelierResources.image(named: "atelier_hero")
                                }()

                                if let coverImage {
                                    Image(nsImage: coverImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: 128)
                                        .frame(maxWidth: .infinity)
                                        .clipped()
                                }

                                VStack(alignment: .leading, spacing: 14) {
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(col.name)
                                                .font(AtelierTheme.editorialTitle(20))
                                                .foregroundStyle(AtelierTheme.inkPrimary)
                                            if !col.subtitle.isEmpty {
                                                Text(col.subtitle)
                                                    .font(AtelierTheme.bodyFont(12.5))
                                                    .foregroundStyle(AtelierTheme.inkSecondary)
                                            }
                                        }
                                        Spacer()
                                        Button("Editar") {
                                            editingCollection = col
                                            showCollectionEditor = true
                                        }
                                        .buttonStyle(.plain)
                                        .font(.caption)
                                        .foregroundStyle(AtelierTheme.inkSecondary)
                                    }

                                    VStack(alignment: .leading, spacing: 6) {
                                        ProgressView(value: progress.progressRatio)
                                            .tint(progress.isPaidOff ? AtelierTheme.positive : accent)
                                        Text(progress.statusHeadline)
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(progress.isPaidOff ? AtelierTheme.positive : AtelierTheme.inkSecondary)
                                    }

                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("INVESTIDO").microEyebrow()
                                            Text(AtelierFormat.brl(progress.totalInvestment)).font(.subheadline.weight(.medium))
                                        }
                                        Spacer()
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("RETORNOU").microEyebrow()
                                            Text(AtelierFormat.brl(progress.revenueAfterFees)).font(.subheadline.weight(.medium))
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("LUCRO").microEyebrow()
                                            Text(AtelierFormat.brl(progress.netProfit))
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(progress.netProfit >= 0 ? AtelierTheme.positive : AtelierTheme.gentleWarm)
                                        }
                                    }
                                }
                                .padding(20)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(AtelierTheme.surface)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(AtelierTheme.hairline, lineWidth: 0.75)
                            )
                            .editorialHoverCard(cornerRadius: 18)
                        }
                    }
                }
            }
            .padding(36)
        }
    }

    private func glyph(for type: ProductType) -> AtelierGlyph {
        switch type {
        case .homeSpray: return .homeSpray
        case .perfume: return .flacon
        case .diffuser: return .botanicalLeaf
        case .candle: return .sparkle
        case .kit: return .giftBox
        case .other: return .essenceDrop
        }
    }

    private func syncDefaults() {
        slotOverrides.removeAll()
        useCustomPrice = false
        customSalePriceText = ""
        if let f = activeFormula {
            wastePct = f.wastePercentage
            marginPct = f.targetMarginPercentage
        } else {
            wastePct = settings.defaultWastePercentage
            marginPct = settings.defaultTargetMarginPercentage
        }
        feePct = settings.defaultPaymentFeePercentage
    }

    private func resolvedIngredient(for item: FormulaItem) -> Ingredient? {
        if let overrideId = slotOverrides[item.slotRole], let found = ingredientById[overrideId] {
            return found
        }
        return ingredientById[item.ingredientId]
    }

    private func candidateIngredients(for item: FormulaItem) -> [Ingredient] {
        let preferred = item.slotRole.preferredCategories
        let filtered = ingredients.filter { preferred.contains($0.category) }
        return filtered.isEmpty ? ingredients : filtered
    }

    private func bindingForOverride(item: FormulaItem) -> Binding<UUID> {
        Binding(
            get: { slotOverrides[item.slotRole] ?? item.ingredientId },
            set: { slotOverrides[item.slotRole] = $0 }
        )
    }

    private func currentCost(for formula: ProductFormula) -> FormulaCostBreakdown {
        let pairs: [(Double, Double)] = formula.items.map { item in
            (resolvedIngredient(for: item)?.averageUnitCost ?? 0, item.quantity)
        }
        return PricingEngine.calculateFormulaCost(items: pairs, wastePercentage: wastePct)
    }

    private func currentPricing(for formula: ProductFormula) -> PricingBreakdown {
        let cost = currentCost(for: formula).totalUnitCost
        let parsed = useCustomPrice ? Double(customSalePriceText.replacingOccurrences(of: ",", with: ".")) : nil
        return PricingEngine.calculatePricing(
            unitCost: cost,
            targetMarginPercentage: marginPct,
            paymentFeePercentage: feePct,
            wholesaleDiscountPercentage: formula.wholesaleDiscountPercentage,
            customSalePrice: parsed
        )
    }

    private func currentUsageSlices(for formula: ProductFormula) -> [IngredientUsageSlice] {
        formula.items.compactMap { item in
            guard let ing = resolvedIngredient(for: item) else { return nil }
            return IngredientUsageSlice(ingredientId: ing.id, ingredientName: ing.name, quantityPerUnit: item.quantity)
        }
    }

    private func customizationSummary(for formula: ProductFormula) -> String {
        formula.items
            .filter { $0.slotRole.isModularSwappable }
            .compactMap { resolvedIngredient(for: $0)?.name }
            .prefix(3)
            .joined(separator: " · ")
    }

    private func copyWhatsAppQuote(formula: ProductFormula, pricing: PricingBreakdown) {
        let text = ExportService.whatsappQuoteText(
            productName: formula.name,
            customizationSummary: customizationSummary(for: formula),
            quantity: 1,
            unitPrice: pricing.effectiveSalePrice,
            totalPrice: pricing.effectiveSalePrice,
            atelierName: settings.atelierName
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        toastMessage = "Orçamento copiado — só colar (⌘V) no WhatsApp."
    }
}

struct ProduceReadyStockSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let formula: ProductFormula
    let customizationSummary: String
    let unitCost: Double
    let suggestedPrice: Double
    let usageSlices: [IngredientUsageSlice]
    let ingredients: [Ingredient]
    let collections: [ProductCollection]
    let onProduced: (Int) -> Void

    @State private var quantity: Int = 2
    @State private var selectedCollectionId: UUID?
    @State private var salePrice: Double = 0

    var body: some View {
        GuidedStepContainer(
            eyebrow: "PRONTA-ENTREGA",
            title: "Produzir para deixar pronto",
            subtitle: "\(formula.name) • \(customizationSummary)",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                AtelierStepperRow(
                    title: "Quantidade a produzir",
                    value: $quantity,
                    range: 1...100,
                    valueFormatter: { "\($0) un." }
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text("PREÇO DE VENDA (R$)")
                        .microEyebrow()
                    TextField("0,00", value: $salePrice, format: .number)
                        .atelierField()
                }
                if !collections.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("COLEÇÃO (OPCIONAL)")
                            .microEyebrow()
                        AtelierOptionalDropdown(
                            items: collections,
                            selection: $selectedCollectionId,
                            noneTitle: "Nenhuma coleção",
                            title: { $0.name }
                        )
                    }
                }
            }
        } footer: {
            HStack {
                Spacer()
                Button("Cancelar") { dismiss() }.buttonStyle(AtelierQuietButtonStyle())
                Button("Confirmar produção") {
                    AtelierStoreActions.produceReadyStock(
                        context: context,
                        productName: formula.name,
                        customizationSummary: customizationSummary,
                        productType: formula.productType,
                        formulaId: formula.id,
                        collectionId: selectedCollectionId,
                        quantity: quantity,
                        unitCost: unitCost,
                        regularSalePrice: salePrice,
                        usageSlices: usageSlices,
                        allIngredients: ingredients
                    )
                    onProduced(quantity)
                    dismiss()
                }
                .buttonStyle(AtelierPrimaryButtonStyle())
            }
        }
        .frame(width: 470)
        .onAppear { salePrice = suggestedPrice }
    }
}

struct CollectionEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let collection: ProductCollection?

    @State private var name: String = ""
    @State private var subtitle: String = ""
    @State private var plannedUnits: Int = 15
    @State private var extraInvestment: Double = 0
    @State private var targetUnitPrice: Double = 115
    @State private var accentHex: String = "#B56774"
    @State private var imageData: Data?

    private let paletteOptions = ["#B56774", "#A98450", "#5B7A63", "#8D6EA8", "#C17A5C"]

    var body: some View {
        GuidedStepContainer(
            eyebrow: "COLEÇÃO",
            title: collection == nil ? "Nova Coleção" : "Editar Coleção",
            subtitle: "Organize caixas e rótulos especiais como edição limitada.",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Nome (ex: Jardim de Peônia)", text: $name)
                    .atelierField()
                TextField("Descrição curta", text: $subtitle)
                    .atelierField()
                AtelierStepperRow(
                    title: "Meta de vendas",
                    value: $plannedUnits,
                    range: 1...200,
                    valueFormatter: { "\($0) un." }
                )
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("INVESTIMENTO EXTRA (R$)").microEyebrow()
                        TextField("0", value: $extraInvestment, format: .number).atelierField()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("PREÇO MÉDIO (R$)").microEyebrow()
                        TextField("115", value: $targetUnitPrice, format: .number).atelierField()
                    }
                }
                HStack(spacing: 10) {
                    Text("Cor:")
                        .font(AtelierTheme.bodyFont(13))
                        .foregroundStyle(AtelierTheme.inkSecondary)
                    ForEach(paletteOptions, id: \.self) { hex in
                        Circle()
                            .fill(AtelierTheme.color(fromHex: hex))
                            .frame(width: 22, height: 22)
                            .overlay(Circle().strokeBorder(AtelierTheme.inkPrimary, lineWidth: accentHex == hex ? 1.8 : 0))
                            .contentShape(Circle())
                            .onTapGesture { accentHex = hex }
                    }
                    Spacer()
                }
                ProductPhotoControl(imageData: $imageData, previewSize: 56)
            }
        } footer: {
            HStack {
                Spacer()
                Button("Cancelar") { dismiss() }.buttonStyle(AtelierQuietButtonStyle())
                Button("Salvar coleção") { save() }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .frame(width: 500)
        .onAppear {
            if let col = collection {
                name = col.name
                subtitle = col.subtitle
                plannedUnits = col.plannedUnits
                extraInvestment = col.extraInvestmentCost
                targetUnitPrice = col.targetUnitPrice
                accentHex = col.accentHex
                imageData = col.imageData
            }
        }
    }

    private func save() {
        let target = collection ?? {
            let created = ProductCollection(name: name)
            context.insert(created)
            return created
        }()
        target.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        target.subtitle = subtitle
        target.plannedUnits = plannedUnits
        target.extraInvestmentCost = max(0, extraInvestment)
        target.targetUnitPrice = max(1, targetUnitPrice)
        target.accentHex = accentHex
        target.imageData = imageData
        try? context.save()
        dismiss()
    }
}
