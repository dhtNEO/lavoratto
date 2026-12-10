import Foundation
import SwiftData

@MainActor
public enum SampleDataSeeder {
    public static func seedIfNeeded(context: ModelContext, now: Date = Date()) {
        let existingSettings = (try? context.fetch(FetchDescriptor<AtelierSettings>())) ?? []
        let existingIngredients = (try? context.fetch(FetchDescriptor<Ingredient>())) ?? []

        if existingSettings.isEmpty {
            context.insert(AtelierSettings())
        } else {
            for item in existingSettings where item.atelierName == "Lavoratto Ateliê" {
                item.atelierName = "Lavoratto Fragrances"
            }
        }

        guard existingIngredients.isEmpty else {
            try? context.save()
            return
        }

        seedSampleCatalog(context: context, now: now)
        try? context.save()
    }

    public static func resetData(context: ModelContext, includeSamples: Bool, now: Date = Date()) {
        deleteAll(OrderRecord.self, in: context)
        deleteAll(PurchaseRecord.self, in: context)
        deleteAll(ExpenseRecord.self, in: context)
        deleteAll(SampleUsageRecord.self, in: context)
        deleteAll(ReadyStockItem.self, in: context)
        deleteAll(ProductFormula.self, in: context)
        deleteAll(FormulaItem.self, in: context)
        deleteAll(Ingredient.self, in: context)
        deleteAll(ProductCollection.self, in: context)
        deleteAll(AtelierSettings.self, in: context)

        context.insert(AtelierSettings())
        if includeSamples {
            seedSampleCatalog(context: context, now: now)
        }
        try? context.save()
    }

    private static func deleteAll<T: PersistentModel>(_ type: T.Type, in context: ModelContext) {
        let records = (try? context.fetch(FetchDescriptor<T>())) ?? []
        for record in records {
            context.delete(record)
        }
    }

    private static func seedSampleCatalog(context: ModelContext, now: Date) {
        let calendar = Calendar.current
        func daysAgo(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: -days, to: now) ?? now
        }

        // MARK: - Ingredients (mix of champions, stagnant essences/boxes, and novelties)
        let alcohol = Ingredient(
            name: "Álcool de Cereais Perfumaria",
            category: .baseLiquid,
            unit: .milliliter,
            stockQuantity: 3200,
            minimumStock: 800,
            averageUnitCost: 0.032,
            supplierName: "Casa das Essências SP",
            lastPurchasedAt: daysAgo(12),
            lastUsedAt: daysAgo(2),
            usageCount: 16,
            totalUsedUnits: 4800
        )
        let fixative = Ingredient(
            name: "Fixador Galaxolide",
            category: .baseLiquid,
            unit: .milliliter,
            stockQuantity: 280,
            minimumStock: 80,
            averageUnitCost: 0.19,
            supplierName: "Casa das Essências SP",
            lastPurchasedAt: daysAgo(25),
            lastUsedAt: daysAgo(2),
            usageCount: 14,
            totalUsedUnits: 210
        )
        let diffuserBase = Ingredient(
            name: "Base Dipropilenoglicol p/ Difusor",
            category: .baseLiquid,
            unit: .milliliter,
            stockQuantity: 1600,
            minimumStock: 500,
            averageUnitCost: 0.045,
            supplierName: "Casa das Essências SP",
            lastPurchasedAt: daysAgo(18),
            lastUsedAt: daysAgo(5),
            usageCount: 7,
            totalUsedUnits: 1400
        )

        // Essences (2 champions, 2 stagnant!)
        let essencePeonia = Ingredient(
            name: "Essência Peônia & Rosas",
            category: .essence,
            unit: .milliliter,
            stockQuantity: 290,
            minimumStock: 100,
            averageUnitCost: 0.42,
            supplierName: "Atelier Aromas",
            lastPurchasedAt: daysAgo(14),
            lastUsedAt: daysAgo(2),
            usageCount: 12,
            totalUsedUnits: 540
        )
        let essenceCapim = Ingredient(
            name: "Essência Capim-Limão & Verbena",
            category: .essence,
            unit: .milliliter,
            stockQuantity: 240,
            minimumStock: 80,
            averageUnitCost: 0.36,
            supplierName: "Atelier Aromas",
            lastPurchasedAt: daysAgo(20),
            lastUsedAt: daysAgo(3),
            usageCount: 9,
            totalUsedUnits: 380
        )
        let essenceLavanda = Ingredient(
            name: "Essência Lavanda Francesa",
            category: .essence,
            unit: .milliliter,
            stockQuantity: 320,
            minimumStock: 60,
            averageUnitCost: 0.38,
            supplierName: "Atelier Aromas",
            isNoveltyPurchase: true,
            lastPurchasedAt: daysAgo(52),
            lastUsedAt: daysAgo(48),
            usageCount: 2,
            totalUsedUnits: 70
        )
        let essenceBaunilha = Ingredient(
            name: "Essência Baunilha & Amêndoas",
            category: .essence,
            unit: .milliliter,
            stockQuantity: 210,
            minimumStock: 60,
            averageUnitCost: 0.48,
            supplierName: "Boutique Olfativa",
            isNoveltyPurchase: true,
            lastPurchasedAt: daysAgo(74),
            lastUsedAt: daysAgo(68),
            usageCount: 1,
            totalUsedUnits: 40
        )
        let essenceFlorLaranjeira = Ingredient(
            name: "Essência Flor de Laranjeira (Novidade)",
            category: .essence,
            unit: .milliliter,
            stockQuantity: 100,
            minimumStock: 40,
            averageUnitCost: 0.54,
            supplierName: "Boutique Olfativa",
            isNoveltyPurchase: true,
            lastPurchasedAt: daysAgo(4),
            lastUsedAt: nil,
            usageCount: 0,
            totalUsedUnits: 0
        )

        // Bottles & Valves
        let bottle250 = Ingredient(
            name: "Frasco Vidro Fosco 250ml + Válvula Dourada",
            category: .bottle,
            unit: .unit,
            stockQuantity: 34,
            minimumStock: 10,
            averageUnitCost: 8.90,
            supplierName: "Vidraria Lumière",
            lastPurchasedAt: daysAgo(15),
            lastUsedAt: daysAgo(2),
            usageCount: 14,
            totalUsedUnits: 46
        )
        let bottlePerfume50 = Ingredient(
            name: "Frasco Cristal 50ml Recravado + Tampa Rose",
            category: .bottle,
            unit: .unit,
            stockQuantity: 18,
            minimumStock: 6,
            averageUnitCost: 11.40,
            supplierName: "Vidraria Lumière",
            lastPurchasedAt: daysAgo(22),
            lastUsedAt: daysAgo(4),
            usageCount: 8,
            totalUsedUnits: 22
        )
        let bottleDiffuser200 = Ingredient(
            name: "Frasco Difusor Âmbar 200ml + 6 Varetas",
            category: .bottle,
            unit: .unit,
            stockQuantity: 15,
            minimumStock: 5,
            averageUnitCost: 9.60,
            supplierName: "Vidraria Lumière",
            lastPurchasedAt: daysAgo(19),
            lastUsedAt: daysAgo(5),
            usageCount: 6,
            totalUsedUnits: 15
        )

        // Boxes & Labels
        let boxLinho = Ingredient(
            name: "Caixa Rígida Linho Rosé com Visor",
            category: .boxPackaging,
            unit: .unit,
            stockQuantity: 14,
            minimumStock: 5,
            averageUnitCost: 7.50,
            supplierName: "Cartonagem Bella",
            lastPurchasedAt: daysAgo(11),
            lastUsedAt: daysAgo(2),
            usageCount: 9,
            totalUsedUnits: 21
        )
        let boxFloral = Ingredient(
            name: "Caixa Kraft Floral Dourado (Edição Passada)",
            category: .boxPackaging,
            unit: .unit,
            stockQuantity: 11,
            minimumStock: 4,
            averageUnitCost: 6.20,
            supplierName: "Cartonagem Bella",
            isNoveltyPurchase: true,
            lastPurchasedAt: daysAgo(55),
            lastUsedAt: daysAgo(45),
            usageCount: 2,
            totalUsedUnits: 9
        )
        let labelBotanico = Ingredient(
            name: "Rótulo Couchê Botânico Lavoratto + Fita Cetim",
            category: .labelRibbon,
            unit: .unit,
            stockQuantity: 48,
            minimumStock: 15,
            averageUnitCost: 2.10,
            supplierName: "Gráfica Fina",
            lastPurchasedAt: daysAgo(14),
            lastUsedAt: daysAgo(2),
            usageCount: 15,
            totalUsedUnits: 52
        )
        let labelOuro = Ingredient(
            name: "Rótulo Hot Stamping Champagne + Tag",
            category: .labelRibbon,
            unit: .unit,
            stockQuantity: 22,
            minimumStock: 8,
            averageUnitCost: 3.40,
            supplierName: "Gráfica Fina",
            isNoveltyPurchase: true,
            lastPurchasedAt: daysAgo(5),
            lastUsedAt: daysAgo(3),
            usageCount: 3,
            totalUsedUnits: 8
        )

        let allIngredients = [
            alcohol, fixative, diffuserBase,
            essencePeonia, essenceCapim, essenceLavanda, essenceBaunilha, essenceFlorLaranjeira,
            bottle250, bottlePerfume50, bottleDiffuser200,
            boxLinho, boxFloral, labelBotanico, labelOuro
        ]
        for item in allIngredients {
            context.insert(item)
        }

        // MARK: - Collections
        let colPeonia = ProductCollection(
            name: "Jardim de Peônia",
            subtitle: "Caixas rosé com laço de cetim — Dia das Mães & Presentes",
            plannedUnits: 15,
            extraInvestmentCost: 140.0,
            targetUnitPrice: 118.0,
            accentHex: "#C47482",
            symbolName: "camera.macro",
            createdAt: daysAgo(26),
            notes: "Foco em kits de Home Spray 250ml com caixa rígida."
        )
        let colBaunilha = ProductCollection(
            name: "Noite de Baunilha",
            subtitle: "Edição limitada aconchegante — rótulo hot stamping",
            plannedUnits: 12,
            extraInvestmentCost: 110.0,
            targetUnitPrice: 145.0,
            accentHex: "#C29B61",
            symbolName: "moon.stars.fill",
            createdAt: daysAgo(9),
            notes: "Perfumes 50ml com frasco cristal."
        )
        context.insert(colPeonia)
        context.insert(colBaunilha)

        // MARK: - Modular Formulas
        let homeSprayFormula = ProductFormula(
            name: "Home Spray Signature 250ml",
            productType: .homeSpray,
            volumeLabel: "250 ml",
            wastePercentage: 4.0,
            targetMarginPercentage: 56.0,
            wholesaleDiscountPercentage: 25.0,
            notes: "Fórmula base 15% de essência para sala e enxoval."
        )
        context.insert(homeSprayFormula)
        homeSprayFormula.items = [
            FormulaItem(ingredientId: alcohol.id, ingredientName: alcohol.name, slotRole: .baseFormula, quantity: 205, formula: homeSprayFormula),
            FormulaItem(ingredientId: fixative.id, ingredientName: fixative.name, slotRole: .baseFormula, quantity: 8, formula: homeSprayFormula),
            FormulaItem(ingredientId: essencePeonia.id, ingredientName: essencePeonia.name, slotRole: .essence, quantity: 37, formula: homeSprayFormula),
            FormulaItem(ingredientId: bottle250.id, ingredientName: bottle250.name, slotRole: .bottle, quantity: 1, formula: homeSprayFormula),
            FormulaItem(ingredientId: boxLinho.id, ingredientName: boxLinho.name, slotRole: .packaging, quantity: 1, formula: homeSprayFormula),
            FormulaItem(ingredientId: labelBotanico.id, ingredientName: labelBotanico.name, slotRole: .label, quantity: 1, formula: homeSprayFormula)
        ]

        let perfumeFormula = ProductFormula(
            name: "Eau de Parfum Lavoratto 50ml",
            productType: .perfume,
            volumeLabel: "50 ml",
            wastePercentage: 5.0,
            targetMarginPercentage: 60.0,
            wholesaleDiscountPercentage: 20.0,
            notes: "Alta concentração (22% de essência) com maceração mínima de 7 dias."
        )
        context.insert(perfumeFormula)
        perfumeFormula.items = [
            FormulaItem(ingredientId: alcohol.id, ingredientName: alcohol.name, slotRole: .baseFormula, quantity: 36, formula: perfumeFormula),
            FormulaItem(ingredientId: fixative.id, ingredientName: fixative.name, slotRole: .baseFormula, quantity: 3, formula: perfumeFormula),
            FormulaItem(ingredientId: essenceBaunilha.id, ingredientName: essenceBaunilha.name, slotRole: .essence, quantity: 11, formula: perfumeFormula),
            FormulaItem(ingredientId: bottlePerfume50.id, ingredientName: bottlePerfume50.name, slotRole: .bottle, quantity: 1, formula: perfumeFormula),
            FormulaItem(ingredientId: boxLinho.id, ingredientName: boxLinho.name, slotRole: .packaging, quantity: 1, formula: perfumeFormula),
            FormulaItem(ingredientId: labelOuro.id, ingredientName: labelOuro.name, slotRole: .label, quantity: 1, formula: perfumeFormula)
        ]

        let diffuserFormula = ProductFormula(
            name: "Difusor de Varetas 200ml",
            productType: .diffuser,
            volumeLabel: "200 ml",
            wastePercentage: 4.0,
            targetMarginPercentage: 55.0,
            wholesaleDiscountPercentage: 25.0,
            notes: "Ideal para banheiros e halls de entrada."
        )
        context.insert(diffuserFormula)
        diffuserFormula.items = [
            FormulaItem(ingredientId: alcohol.id, ingredientName: alcohol.name, slotRole: .baseFormula, quantity: 110, formula: diffuserFormula),
            FormulaItem(ingredientId: diffuserBase.id, ingredientName: diffuserBase.name, slotRole: .baseFormula, quantity: 60, formula: diffuserFormula),
            FormulaItem(ingredientId: essenceCapim.id, ingredientName: essenceCapim.name, slotRole: .essence, quantity: 30, formula: diffuserFormula),
            FormulaItem(ingredientId: bottleDiffuser200.id, ingredientName: bottleDiffuser200.name, slotRole: .bottle, quantity: 1, formula: diffuserFormula),
            FormulaItem(ingredientId: labelBotanico.id, ingredientName: labelBotanico.name, slotRole: .label, quantity: 1, formula: diffuserFormula)
        ]

        // MARK: - Ready Stock (including older items ready for Modo Desapego)
        let ready1 = ReadyStockItem(
            productName: "Home Spray 250ml — Lavanda Francesa",
            customizationSummary: "Caixa Kraft Floral • Rótulo Botânico",
            productType: .homeSpray,
            formulaId: homeSprayFormula.id,
            quantityAvailable: 4,
            unitCost: 39.20,
            regularSalePrice: 108.00,
            producedAt: daysAgo(54),
            notes: "Sobrou de lote de feira"
        )
        let ready2 = ReadyStockItem(
            productName: "Eau de Parfum 50ml — Baunilha & Amêndoas",
            customizationSummary: "Frasco Cristal Rose • Rótulo Ouro",
            productType: .perfume,
            formulaId: perfumeFormula.id,
            collectionId: colBaunilha.id,
            quantityAvailable: 3,
            unitCost: 29.80,
            regularSalePrice: 145.00,
            producedAt: daysAgo(39),
            notes: "Pronta-entrega do teste inicial"
        )
        let ready3 = ReadyStockItem(
            productName: "Difusor 200ml — Capim-Limão",
            customizationSummary: "Frasco Âmbar + 6 Varetas",
            productType: .diffuser,
            formulaId: diffuserFormula.id,
            quantityAvailable: 2,
            unitCost: 28.10,
            regularSalePrice: 92.00,
            producedAt: daysAgo(12)
        )
        context.insert(ready1)
        context.insert(ready2)
        context.insert(ready3)

        // MARK: - Purchases (current + previous months)
        let purchases: [PurchaseRecord] = [
            PurchaseRecord(
                ingredientId: bottle250.id,
                ingredientName: bottle250.name,
                category: .bottle,
                packQuantity: 50,
                packUnit: .unit,
                baseQuantityAdded: 50,
                totalCost: 445.00,
                unitCostInBase: 8.90,
                supplierName: "Vidraria Lumière",
                purchasedAt: daysAgo(15),
                isNoveltySpend: false,
                collectionId: colPeonia.id
            ),
            PurchaseRecord(
                ingredientId: essenceFlorLaranjeira.id,
                ingredientName: essenceFlorLaranjeira.name,
                category: .essence,
                packQuantity: 100,
                packUnit: .milliliter,
                baseQuantityAdded: 100,
                totalCost: 54.00,
                unitCostInBase: 0.54,
                supplierName: "Boutique Olfativa",
                purchasedAt: daysAgo(4),
                isNoveltySpend: true
            ),
            PurchaseRecord(
                ingredientId: labelOuro.id,
                ingredientName: labelOuro.name,
                category: .labelRibbon,
                packQuantity: 30,
                packUnit: .unit,
                baseQuantityAdded: 30,
                totalCost: 102.00,
                unitCostInBase: 3.40,
                supplierName: "Gráfica Fina",
                purchasedAt: daysAgo(5),
                isNoveltySpend: true,
                collectionId: colBaunilha.id
            ),
            PurchaseRecord(
                ingredientId: boxLinho.id,
                ingredientName: boxLinho.name,
                category: .boxPackaging,
                packQuantity: 20,
                packUnit: .unit,
                baseQuantityAdded: 20,
                totalCost: 150.00,
                unitCostInBase: 7.50,
                supplierName: "Cartonagem Bella",
                purchasedAt: daysAgo(11),
                isNoveltySpend: false,
                collectionId: colPeonia.id
            ),
            PurchaseRecord(
                ingredientId: alcohol.id,
                ingredientName: alcohol.name,
                category: .baseLiquid,
                packQuantity: 5,
                packUnit: .liter,
                baseQuantityAdded: 5000,
                totalCost: 160.00,
                unitCostInBase: 0.032,
                supplierName: "Casa das Essências SP",
                purchasedAt: daysAgo(40),
                isNoveltySpend: false
            ),
            PurchaseRecord(
                ingredientId: essencePeonia.id,
                ingredientName: essencePeonia.name,
                category: .essence,
                packQuantity: 500,
                packUnit: .milliliter,
                baseQuantityAdded: 500,
                totalCost: 210.00,
                unitCostInBase: 0.42,
                supplierName: "Atelier Aromas",
                purchasedAt: daysAgo(35),
                isNoveltySpend: false
            )
        ]
        for p in purchases { context.insert(p) }

        // MARK: - Orders (this month + last 2 months so charts & collections shine)
        func encodeSlices(for formula: ProductFormula) -> String {
            let slices = formula.items.map {
                IngredientUsageSlice(ingredientId: $0.ingredientId, ingredientName: $0.ingredientName, quantityPerUnit: $0.quantity)
            }
            return (try? String(data: JSONEncoder().encode(slices), encoding: .utf8)) ?? "[]"
        }
        let homeSpraySlices = encodeSlices(for: homeSprayFormula)
        let perfumeSlices = encodeSlices(for: perfumeFormula)
        let diffuserSlices = encodeSlices(for: diffuserFormula)

        let orders: [OrderRecord] = [
            OrderRecord(
                customerName: "Camila Ferreira",
                productName: "Home Spray Signature 250ml",
                customizationSummary: "Peônia & Rosas • Caixa Linho Rosé",
                formulaId: homeSprayFormula.id,
                collectionId: colPeonia.id,
                quantity: 4,
                unitCost: 42.10,
                unitSalePrice: 118.00,
                paymentFeePercentage: 4.0,
                channel: .whatsapp,
                kind: .madeToOrder,
                status: .delivered,
                orderedAt: daysAgo(8),
                deliveredAt: daysAgo(6),
                inventoryDeducted: true,
                usedIngredientSummaryJSON: homeSpraySlices
            ),
            OrderRecord(
                customerName: "Mariana Azevedo",
                productName: "Home Spray Signature 250ml",
                customizationSummary: "Peônia & Rosas • Caixa Linho Rosé",
                formulaId: homeSprayFormula.id,
                collectionId: colPeonia.id,
                quantity: 3,
                unitCost: 42.10,
                unitSalePrice: 118.00,
                paymentFeePercentage: 3.5,
                channel: .instagram,
                kind: .madeToOrder,
                status: .delivered,
                orderedAt: daysAgo(5),
                deliveredAt: daysAgo(3),
                inventoryDeducted: true,
                usedIngredientSummaryJSON: homeSpraySlices
            ),
            OrderRecord(
                customerName: "Juliana Costa",
                productName: "Eau de Parfum Lavoratto 50ml",
                customizationSummary: "Baunilha & Amêndoas • Rótulo Ouro",
                formulaId: perfumeFormula.id,
                collectionId: colBaunilha.id,
                quantity: 2,
                unitCost: 29.80,
                unitSalePrice: 145.00,
                paymentFeePercentage: 4.0,
                channel: .whatsapp,
                kind: .madeToOrder,
                status: .delivered,
                orderedAt: daysAgo(4),
                deliveredAt: daysAgo(2),
                inventoryDeducted: true,
                usedIngredientSummaryJSON: perfumeSlices
            ),
            OrderRecord(
                customerName: "Beatriz Nogueira",
                productName: "Difusor de Varetas 200ml",
                customizationSummary: "Capim-Limão & Verbena • Frasco Âmbar",
                formulaId: diffuserFormula.id,
                quantity: 3,
                unitCost: 28.10,
                unitSalePrice: 92.00,
                paymentFeePercentage: 4.0,
                channel: .inPerson,
                kind: .readyStock,
                status: .delivered,
                orderedAt: daysAgo(10),
                deliveredAt: daysAgo(10),
                inventoryDeducted: true,
                usedIngredientSummaryJSON: diffuserSlices
            ),
            OrderRecord(
                customerName: "Patrícia Ramos",
                productName: "Home Spray 250ml — Lavanda Francesa",
                customizationSummary: "Combo Desapego • Caixa Floral",
                readyStockItemId: ready1.id,
                quantity: 2,
                unitCost: 39.20,
                unitSalePrice: 68.00,
                paymentFeePercentage: 0.0,
                channel: .instagram,
                kind: .clearance,
                status: .delivered,
                orderedAt: daysAgo(3),
                deliveredAt: daysAgo(2),
                inventoryDeducted: true
            ),
            OrderRecord(
                customerName: "Helena Duarte",
                productName: "Home Spray Signature 250ml",
                customizationSummary: "Peônia & Rosas • Rótulo Ouro",
                formulaId: homeSprayFormula.id,
                collectionId: colPeonia.id,
                quantity: 5,
                unitCost: 43.40,
                unitSalePrice: 122.00,
                paymentFeePercentage: 4.0,
                channel: .whatsapp,
                kind: .madeToOrder,
                status: .inProduction,
                orderedAt: daysAgo(1),
                deliveredAt: nil,
                inventoryDeducted: false,
                usedIngredientSummaryJSON: homeSpraySlices
            ),
            // Previous month orders
            OrderRecord(
                customerName: "Clínica Bella Pele",
                productName: "Difusor de Varetas 200ml",
                customizationSummary: "Capim-Limão • Lote Lembrancinha",
                formulaId: diffuserFormula.id,
                quantity: 8,
                unitCost: 28.10,
                unitSalePrice: 84.00,
                paymentFeePercentage: 3.0,
                channel: .whatsapp,
                kind: .madeToOrder,
                status: .delivered,
                orderedAt: daysAgo(36),
                deliveredAt: daysAgo(33),
                inventoryDeducted: true,
                usedIngredientSummaryJSON: diffuserSlices
            ),
            OrderRecord(
                customerName: "Renata Mello",
                productName: "Home Spray Signature 250ml",
                customizationSummary: "Peônia & Rosas • Caixa Linho Rosé",
                formulaId: homeSprayFormula.id,
                collectionId: colPeonia.id,
                quantity: 4,
                unitCost: 42.10,
                unitSalePrice: 118.00,
                paymentFeePercentage: 4.0,
                channel: .instagram,
                kind: .madeToOrder,
                status: .delivered,
                orderedAt: daysAgo(22),
                deliveredAt: daysAgo(20),
                inventoryDeducted: true,
                usedIngredientSummaryJSON: homeSpraySlices
            ),
            // Two months ago
            OrderRecord(
                customerName: "Feira Botânica",
                productName: "Home Spray Signature 250ml",
                customizationSummary: "Capim-Limão & Peônia",
                formulaId: homeSprayFormula.id,
                quantity: 7,
                unitCost: 41.50,
                unitSalePrice: 112.00,
                paymentFeePercentage: 4.5,
                channel: .fair,
                kind: .readyStock,
                status: .delivered,
                orderedAt: daysAgo(65),
                deliveredAt: daysAgo(65),
                inventoryDeducted: true
            )
        ]
        for o in orders { context.insert(o) }

        // MARK: - Sample & Gift Usages
        let sampleUsages: [SampleUsageRecord] = [
            SampleUsageRecord(
                ingredientId: essenceFlorLaranjeira.id,
                ingredientName: essenceFlorLaranjeira.name,
                unit: essenceFlorLaranjeira.unit,
                quantityUsed: 15,
                estimatedCost: 15 * essenceFlorLaranjeira.averageUnitCost,
                reason: .formulaTest,
                date: daysAgo(3),
                notes: "Teste de fixação no álcool"
            ),
            SampleUsageRecord(
                ingredientId: boxFloral.id,
                ingredientName: boxFloral.name,
                unit: boxFloral.unit,
                quantityUsed: 1,
                estimatedCost: boxFloral.averageUnitCost,
                reason: .clientGift,
                date: daysAgo(6),
                notes: "Mimo no pedido da Camila"
            )
        ]
        for s in sampleUsages { context.insert(s) }

        // MARK: - Expenses
        let expenses: [ExpenseRecord] = [
            ExpenseRecord(title: "DAS MEI Mensal", category: .taxesFees, amount: 75.90, date: daysAgo(7), isRecurring: true),
            ExpenseRecord(title: "Sacolas de Papel Kraft + Papel Seda", category: .shippingSupplies, amount: 88.00, date: daysAgo(13)),
            ExpenseRecord(title: "Impulsionamento Instagram (Reels Coleção)", category: .marketingDesign, amount: 95.00, date: daysAgo(6)),
            ExpenseRecord(title: "DAS MEI Mensal", category: .taxesFees, amount: 75.90, date: daysAgo(37), isRecurring: true),
            ExpenseRecord(title: "Frete Insumos Vidraria", category: .shippingSupplies, amount: 48.00, date: daysAgo(38))
        ]
        for e in expenses { context.insert(e) }
    }
}
