import Foundation
import SwiftData
import Testing
@testable import LavorattoCore

@Suite("LavorattoCore Domain Tests")
struct LavorattoCoreTests {
    @Test("Pack unit conversions convert liters, kg, and packs into base units")
    func packConversions() {
        #expect(PurchasePackUnit.liter.toBaseQuantity(2.5) == 2500)
        #expect(PurchasePackUnit.kilogram.toBaseQuantity(1.2) == 1200)
        #expect(PurchasePackUnit.dozen.toBaseQuantity(3) == 36)
        #expect(PurchasePackUnit.fiftyPack.toBaseQuantity(2) == 100)
        #expect(PurchasePackUnit.hundredPack.toBaseQuantity(1) == 100)
    }

    @Test("Weighted average cost handles initial empty stock and subsequent restocks")
    func weightedAverageCost() {
        let first = PricingEngine.weightedAverageCost(
            currentStock: 0,
            currentAvgCost: 0,
            addedQuantity: 1000,
            purchaseTotalCost: 40
        )
        #expect(abs(first - 0.04) < 0.0001)

        // 500ml left @ 0.04 (20.00) + 500ml bought @ 0.08 (40.00) => 60 / 1000 = 0.06
        let second = PricingEngine.weightedAverageCost(
            currentStock: 500,
            currentAvgCost: first,
            addedQuantity: 500,
            purchaseTotalCost: 40
        )
        #expect(abs(second - 0.06) < 0.0001)
    }

    @Test("Formula cost includes waste and pricing engine protects margin safely")
    func formulaCostAndPricing() {
        let cost = PricingEngine.calculateFormulaCost(
            items: [(unitCost: 0.40, quantity: 30), (unitCost: 8.80, quantity: 1)],
            wastePercentage: 5.0
        )
        // Raw = 12 + 8.8 = 20.8; waste = 1.04; total = 21.84
        #expect(abs(cost.rawSubtotal - 20.80) < 0.001)
        #expect(abs(cost.wasteCost - 1.04) < 0.001)
        #expect(abs(cost.totalUnitCost - 21.84) < 0.001)

        let pricing = PricingEngine.calculatePricing(
            unitCost: cost.totalUnitCost,
            targetMarginPercentage: 55.0,
            paymentFeePercentage: 4.0
        )
        #expect(pricing.suggestedRetailPrice > cost.totalUnitCost)
        #expect(pricing.netProfit > 0)
        #expect(!pricing.isBelowCost)

        // Extreme slider guard: never produces NaN or negative suggested price
        let extreme = PricingEngine.calculatePricing(
            unitCost: 20,
            targetMarginPercentage: 95,
            paymentFeePercentage: 30
        )
        #expect(extreme.suggestedRetailPrice.isFinite)
        #expect(extreme.suggestedRetailPrice > 20)

        let clearance = PricingEngine.clearancePricing(unitCost: 30, paymentFeePercentage: 4.0)
        #expect(clearance.minimumBreakEvenPrice >= 31.25)
        #expect(clearance.suggestedQuickSalePrice >= clearance.minimumBreakEvenPrice)
    }

    @Test("Shelf advisor detects stagnant items and suggests zero-cost craft ideas")
    func shelfAdvisorIdeas() {
        let now = Date()
        let cal = Calendar.current
        let daysAgo50 = cal.date(byAdding: .day, value: -50, to: now)!
        let daysAgo2 = cal.date(byAdding: .day, value: -2, to: now)!

        let alcohol = IngredientSnapshot(
            id: UUID(),
            name: "Álcool de Cereais",
            category: .baseLiquid,
            unit: .milliliter,
            stockQuantity: 1000,
            minimumStock: 200,
            averageUnitCost: 0.03,
            lastUsedAt: daysAgo2,
            usageCount: 8
        )
        let activeEssence = IngredientSnapshot(
            id: UUID(),
            name: "Peônia",
            category: .essence,
            unit: .milliliter,
            stockQuantity: 100,
            minimumStock: 30,
            averageUnitCost: 0.40,
            lastUsedAt: daysAgo2,
            usageCount: 7
        )
        let stagnantEssence = IngredientSnapshot(
            id: UUID(),
            name: "Lavanda Esquecida",
            category: .essence,
            unit: .milliliter,
            stockQuantity: 120,
            minimumStock: 20,
            averageUnitCost: 0.35,
            lastUsedAt: daysAgo50,
            usageCount: 1
        )
        let bottle = IngredientSnapshot(
            id: UUID(),
            name: "Frasco 250ml",
            category: .bottle,
            unit: .unit,
            stockQuantity: 5,
            minimumStock: 2,
            averageUnitCost: 8.5,
            lastUsedAt: daysAgo2,
            usageCount: 8
        )

        #expect(ShelfAdvisor.shelfStatus(for: activeEssence, now: now) == .champion)
        #expect(ShelfAdvisor.shelfStatus(for: stagnantEssence, now: now) == .stagnant30)

        let formula = FormulaSnapshot(
            id: UUID(),
            name: "Home Spray 250ml",
            productType: .homeSpray,
            items: [
                FormulaItemSnapshot(id: UUID(), ingredientId: alcohol.id, ingredientName: alcohol.name, slotRole: .baseFormula, quantity: 215),
                FormulaItemSnapshot(id: UUID(), ingredientId: activeEssence.id, ingredientName: activeEssence.name, slotRole: .essence, quantity: 35),
                FormulaItemSnapshot(id: UUID(), ingredientId: bottle.id, ingredientName: bottle.name, slotRole: .bottle, quantity: 1)
            ]
        )

        let ideas = ShelfAdvisor.generateCraftIdeas(
            formulas: [formula],
            ingredients: [alcohol, activeEssence, stagnantEssence, bottle],
            now: now
        )
        #expect(ideas.contains { $0.essenceName == "Lavanda Esquecida" && $0.maxBuildableUnits == 3 })
    }

    @Test("Volume simulator distinguishes worth-it champions from slow-turnover ornaments")
    func volumeSimulatorVerdicts() {
        let championSim = VolumeSimulator.simulate(
            smallQty: 50,
            smallTotalPrice: 450,
            bulkQty: 200,
            bulkTotalPrice: 1200,
            usagePerProduct: 1,
            estimatedMonthlyProducts: 55
        )
        #expect(championSim.verdict == .worthIt)
        #expect(championSim.savingsPerProduct > 0)

        let ornamentSim = VolumeSimulator.simulate(
            smallQty: 50,
            smallTotalPrice: 450,
            bulkQty: 200,
            bulkTotalPrice: 1200,
            usagePerProduct: 1,
            estimatedMonthlyProducts: 5
        )
        #expect(ornamentSim.verdict == .notWorthIt)
    }

    @Test("Financial calculator separates sales profit from free cash and tracks Verba Criativa")
    func financialCalculatorReconciliation() {
        let now = Date()
        let orders = [
            OrderSnapshot(
                id: UUID(),
                productName: "Home Spray",
                quantity: 10,
                unitCost: 40,
                unitSalePrice: 100,
                paymentFeePercentage: 4.0,
                kind: .madeToOrder,
                status: .delivered,
                orderedAt: now,
                deliveredAt: now
            )
        ]
        let purchases = [
            PurchaseSnapshot(id: UUID(), ingredientId: UUID(), ingredientName: "Frasco", category: .bottle, totalCost: 300, purchasedAt: now, isNoveltySpend: false),
            PurchaseSnapshot(id: UUID(), ingredientId: UUID(), ingredientName: "Essência Nova", category: .essence, totalCost: 80, purchasedAt: now, isNoveltySpend: true)
        ]
        let expenses = [
            ExpenseSnapshot(id: UUID(), title: "MEI", category: .taxesFees, amount: 70, date: now)
        ]
        let settings = SettingsSnapshot(creativeBudgetMode: .percentageOfProfit, creativeBudgetValue: 20.0)

        let summary = FinancialCalculator.monthlySummary(
            month: now,
            orders: orders,
            purchases: purchases,
            expenses: expenses,
            settings: settings
        )

        // Gross = 1000, Fees = 40, COGS = 400, Expenses = 70 => Sales profit = 490
        #expect(abs(summary.salesNetProfit - 490) < 0.01)
        // Free cash = 1000 - 40 - 70 - 380 = 510
        #expect(abs(summary.freeCashFlow - 510) < 0.01)
        // Creative allowance = 20% of 490 = 98, used = 80, remaining = 18
        #expect(abs(summary.creativeBudgetAllowance - 98) < 0.01)
        #expect(abs(summary.creativeBudgetRemaining - 18) < 0.01)
    }

    @Test("Collection tracker computes break-even units and paid-off state")
    func collectionTrackerBreakEven() {
        let colId = UUID()
        let col = CollectionSnapshot(id: colId, name: "Jardim", plannedUnits: 10, extraInvestmentCost: 100, targetUnitPrice: 100)
        let purchases = [
            PurchaseSnapshot(id: UUID(), ingredientId: UUID(), ingredientName: "Caixas", category: .boxPackaging, totalCost: 200, collectionId: colId)
        ]
        let orders = [
            OrderSnapshot(id: UUID(), productName: "Spray", collectionId: colId, quantity: 4, unitCost: 30, unitSalePrice: 100, paymentFeePercentage: 0, status: .delivered)
        ]

        let progress = CollectionTracker.progress(for: col, orders: orders, purchases: purchases, readyStock: [])
        #expect(progress.isPaidOff)
        #expect(abs(progress.totalInvestment - 300) < 0.01)
        #expect(abs(progress.netProfit - 100) < 0.01)
    }

    @Test("SwiftData in-memory seeder populates catalog and supports full reset")
    @MainActor
    func swiftDataSeeder() throws {
        let schema = Schema([
            Ingredient.self,
            PurchaseRecord.self,
            ProductFormula.self,
            FormulaItem.self,
            ReadyStockItem.self,
            ProductCollection.self,
            OrderRecord.self,
            ExpenseRecord.self,
            SampleUsageRecord.self,
            AtelierSettings.self
        ])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        SampleDataSeeder.seedIfNeeded(context: context)
        let ingredients = try context.fetch(FetchDescriptor<Ingredient>())
        let formulas = try context.fetch(FetchDescriptor<ProductFormula>())
        let samples = try context.fetch(FetchDescriptor<SampleUsageRecord>())
        #expect(ingredients.count >= 12)
        #expect(formulas.count >= 3)
        #expect(samples.count >= 2)

        SampleDataSeeder.resetData(context: context, includeSamples: false)
        let emptyIngredients = try context.fetch(FetchDescriptor<Ingredient>())
        let emptySamples = try context.fetch(FetchDescriptor<SampleUsageRecord>())
        let settings = try context.fetch(FetchDescriptor<AtelierSettings>())
        #expect(emptyIngredients.isEmpty)
        #expect(emptySamples.isEmpty)
        #expect(settings.count == 1)
    }

    @Test("SaleWorkflowMachine routes made-to-order through customize and skips customize for ready stock/clearance")
    func saleStateMachineTransitions() {
        var mto = SaleWorkflowMachine(source: .madeToOrder, formulaId: UUID())
        #expect(mto.visibleSteps == [.chooseSource, .customize, .customerAndPrice])
        #expect(mto.currentStepNumber == 1)
        mto.next(hasValidSelection: true)
        #expect(mto.step == .customize)
        mto.next(hasValidSelection: true)
        #expect(mto.step == .customerAndPrice)
        mto.back()
        #expect(mto.step == .customize)

        var ready = SaleWorkflowMachine(source: .readyStock, readyStockItemId: UUID())
        #expect(ready.visibleSteps == [.chooseSource, .customerAndPrice])
        #expect(ready.alreadyDelivered)
        ready.next(hasValidSelection: true)
        #expect(ready.step == .customerAndPrice)
        ready.back()
        #expect(ready.step == .chooseSource)
    }

    @Test("PurchaseWorkflowMachine supports inline new item and converts pack quantities accurately")
    func purchaseStateMachine() {
        var machine = PurchaseWorkflowMachine()
        #expect(!machine.canAdvance())
        machine.isCreatingNewItem = true
        machine.newItemName = "Essência Figo"
        #expect(machine.canAdvance())
        machine.next()
        #expect(machine.step == .quantityAndPrice)

        machine.packUnit = .liter
        machine.packQuantity = 1.5
        machine.totalCost = 300
        #expect(machine.convertedBaseQuantity == 1500)
        #expect(abs(machine.computedUnitCost - 0.2) < 0.0001)
        machine.next()
        #expect(machine.step == .intentCheck)
        machine.next()
        #expect(machine.step == .done)
    }

    @Test("FormulaWorkflowMachine generates smart starter templates by product type")
    func formulaStateMachineTemplates() {
        let base = IngredientSnapshot(id: UUID(), name: "Álcool", category: .baseLiquid, unit: .milliliter, stockQuantity: 1000, minimumStock: 100, averageUnitCost: 0.03)
        let ess = IngredientSnapshot(id: UUID(), name: "Peônia", category: .essence, unit: .milliliter, stockQuantity: 200, minimumStock: 20, averageUnitCost: 0.4)
        let bottle = IngredientSnapshot(id: UUID(), name: "Frasco", category: .bottle, unit: .unit, stockQuantity: 20, minimumStock: 5, averageUnitCost: 8.5)

        let slots = FormulaWorkflowMachine.suggestedSlots(for: .homeSpray, availableIngredients: [base, ess, bottle])
        #expect(slots.count >= 3)
        #expect(slots.contains { $0.slotRole == .essence && $0.ingredientId == ess.id })

        var machine = FormulaWorkflowMachine()
        machine.name = "Home Spray Figo"
        machine.slots = slots
        #expect(machine.canAdvance())
        machine.next()
        #expect(machine.step == .ingredients)
        machine.next()
        #expect(machine.step == .pricing)
        machine.next()
        #expect(machine.step == .done)
    }

    @Test("InventoryReversalEngine reverses and adjusts purchases without drifting or zeroing cost")
    func purchaseReversalAndAdjustment() {
        // Suppose 500ml @ 0.04 (R$ 20) + purchase 500ml @ 0.08 (R$ 40) => 1000ml @ 0.06
        let reversed = InventoryReversalEngine.reversePurchase(
            currentStock: 1000,
            currentAvgCost: 0.06,
            removedBaseQuantity: 500,
            removedTotalCost: 40
        )
        #expect(abs(reversed.newStock - 500) < 0.0001)
        #expect(abs(reversed.newAverageUnitCost - 0.04) < 0.0001)

        // When stock reaches 0, keep last known average cost (> 0)
        let emptied = InventoryReversalEngine.reversePurchase(
            currentStock: 100,
            currentAvgCost: 0.50,
            removedBaseQuantity: 100,
            removedTotalCost: 50
        )
        #expect(emptied.newStock == 0)
        #expect(abs(emptied.newAverageUnitCost - 0.50) < 0.0001)

        // Adjust wrong purchase (500ml @ R$ 40 -> 500ml @ R$ 30) => 500ml @ 0.04 + 500ml @ 0.06 = 1000ml @ 0.05
        let adjusted = InventoryReversalEngine.adjustPurchase(
            currentStock: 1000,
            currentAvgCost: 0.06,
            oldBaseQuantity: 500,
            oldTotalCost: 40,
            newBaseQuantity: 500,
            newTotalCost: 30
        )
        #expect(abs(adjusted.newStock - 1000) < 0.0001)
        #expect(abs(adjusted.newAverageUnitCost - 0.05) < 0.0001)
    }

    @Test("InventoryReversalEngine computes exact order stock deltas across status and quantity changes")
    func orderStockDeltas() {
        #expect(InventoryReversalEngine.orderStockDelta(oldQuantity: 2, oldDeducted: false, newQuantity: 2, newShouldDeduct: true) == 2)
        #expect(InventoryReversalEngine.orderStockDelta(oldQuantity: 3, oldDeducted: true, newQuantity: 3, newShouldDeduct: false) == -3)
        #expect(InventoryReversalEngine.orderStockDelta(oldQuantity: 2, oldDeducted: true, newQuantity: 5, newShouldDeduct: true) == 3)
        #expect(InventoryReversalEngine.orderStockDelta(oldQuantity: 5, oldDeducted: true, newQuantity: 2, newShouldDeduct: true) == -3)
        #expect(InventoryReversalEngine.orderStockDelta(oldQuantity: 2, oldDeducted: false, newQuantity: 4, newShouldDeduct: false) == 0)
    }

    @Test("KitWorkflowMachine flattens recipes and merges shared ingredients cleanly")
    func kitFlatteningAndTransitions() {
        let alcoholId = UUID()
        let peoniaId = UUID()
        let bottleAId = UUID()
        let bottleBId = UUID()
        let boxId = UUID()

        let sprayFormula = FormulaSnapshot(
            id: UUID(),
            name: "Home Spray",
            productType: .homeSpray,
            items: [
                FormulaItemSnapshot(id: UUID(), ingredientId: alcoholId, ingredientName: "Álcool", slotRole: .baseFormula, quantity: 200),
                FormulaItemSnapshot(id: UUID(), ingredientId: peoniaId, ingredientName: "Peônia", slotRole: .essence, quantity: 35),
                FormulaItemSnapshot(id: UUID(), ingredientId: bottleAId, ingredientName: "Frasco Spray", slotRole: .bottle, quantity: 1)
            ]
        )
        let diffuserFormula = FormulaSnapshot(
            id: UUID(),
            name: "Difusor",
            productType: .diffuser,
            items: [
                FormulaItemSnapshot(id: UUID(), ingredientId: alcoholId, ingredientName: "Álcool", slotRole: .baseFormula, quantity: 120),
                FormulaItemSnapshot(id: UUID(), ingredientId: bottleBId, ingredientName: "Frasco Difusor", slotRole: .bottle, quantity: 1)
            ]
        )

        let slots = KitWorkflowMachine.flattenSlots(
            selectedProducts: [
                KitProductEntry(formulaId: sprayFormula.id, quantity: 2),
                KitProductEntry(formulaId: diffuserFormula.id, quantity: 1)
            ],
            formulas: [sprayFormula, diffuserFormula],
            extraItems: [KitExtraItem(ingredientId: boxId, slotRole: .packaging, quantity: 1)]
        )

        // Alcohol should be merged: 2*200 + 1*120 = 520
        let alcoholSlot = slots.first { $0.ingredientId == alcoholId }
        #expect(alcoholSlot?.quantity == 520)
        #expect(slots.first { $0.ingredientId == peoniaId }?.quantity == 70)
        #expect(slots.first { $0.ingredientId == boxId }?.quantity == 1)

        var machine = KitWorkflowMachine()
        #expect(!machine.canAdvance())
        machine.selectedProducts = [KitProductEntry(formulaId: sprayFormula.id, quantity: 1)]
        #expect(machine.canAdvance())
        machine.next()
        #expect(machine.step == .packagingAndExtras)
        machine.kitName = "Kit Boas-Vindas"
        machine.next()
        #expect(machine.step == .pricing)
        machine.next()
        #expect(machine.step == .done)
    }

    @Test("FinancialCalculator tracks samples and gifts cost separately from COGS")
    func financialSamplesTracking() {
        let now = Date()
        let orders = [
            OrderSnapshot(id: UUID(), productName: "Spray", quantity: 2, unitCost: 30, unitSalePrice: 100, paymentFeePercentage: 0, status: .delivered, orderedAt: now, deliveredAt: now)
        ]
        let samples = [
            SampleUsageSnapshot(id: UUID(), ingredientId: UUID(), ingredientName: "Peônia", unit: .milliliter, quantityUsed: 15, estimatedCost: 7.5, reason: .formulaTest, date: now)
        ]
        let summary = FinancialCalculator.monthlySummary(
            month: now,
            orders: orders,
            purchases: [],
            expenses: [],
            settings: SettingsSnapshot(),
            sampleUsages: samples
        )
        #expect(abs(summary.costOfGoodsSold - 60) < 0.01)
        #expect(abs(summary.samplesAndGiftsCost - 7.5) < 0.01)
        #expect(abs(summary.salesNetProfit - 140) < 0.01)
    }

    @Test("CustomerNotebook aggregates repeat buyers and identifies favorite aroma")
    func customerNotebookProfiles() {
        let now = Date()
        let orders = [
            OrderSnapshot(id: UUID(), customerName: "Camila Ferreira", productName: "Home Spray", customizationSummary: "Peônia & Rosas • Caixa Rosé", quantity: 2, unitCost: 40, unitSalePrice: 120, status: .delivered, orderedAt: now, deliveredAt: now),
            OrderSnapshot(id: UUID(), customerName: "camila ferreira", productName: "Difusor", customizationSummary: "Peônia & Rosas • Vidro Âmbar", quantity: 1, unitCost: 30, unitSalePrice: 95, status: .delivered, orderedAt: now, deliveredAt: now),
            OrderSnapshot(id: UUID(), customerName: "Cliente do Ateliê", productName: "Spray", quantity: 1, unitCost: 40, unitSalePrice: 100, status: .delivered, orderedAt: now, deliveredAt: now),
            OrderSnapshot(id: UUID(), customerName: "Cliente Lavoratto", productName: "Spray", quantity: 1, unitCost: 40, unitSalePrice: 100, status: .delivered, orderedAt: now, deliveredAt: now)
        ]
        let profiles = CustomerNotebook.buildProfiles(from: orders)
        #expect(profiles.count == 1)
        #expect(profiles[0].ordersCount == 2)
        #expect(profiles[0].favoriteAroma == "Peônia & Rosas")
        #expect(abs(profiles[0].totalSpent - 335) < 0.01)

        let invite = ExportService.whatsappCustomerInviteText(
            customerName: profiles[0].displayName,
            favoriteAroma: profiles[0].favoriteAroma
        )
        #expect(invite.contains("Camila"))
        #expect(invite.contains("Peônia & Rosas"))
        #expect(invite.contains("Lavoratto Fragrances"))
    }

    @Test("SaleWorkflowMachine.repeating pre-fills order details and lands on final confirmation step")
    func repeatOrderStateMachine() {
        let formulaId = UUID()
        let defaultEssId = UUID()
        let customEssId = UUID()

        let formula = FormulaSnapshot(
            id: formulaId,
            name: "Home Spray 250ml",
            productType: .homeSpray,
            items: [
                FormulaItemSnapshot(id: UUID(), ingredientId: defaultEssId, ingredientName: "Peônia", slotRole: .essence, quantity: 35)
            ]
        )
        let priorOrder = OrderSnapshot(
            id: UUID(),
            customerName: "Mariana",
            productName: "Home Spray 250ml",
            customizationSummary: "Lavanda",
            formulaId: formulaId,
            quantity: 3,
            unitCost: 40,
            unitSalePrice: 115,
            paymentFeePercentage: 3.5,
            channel: .instagram,
            kind: .madeToOrder,
            status: .delivered
        )
        let slices = [IngredientUsageSlice(ingredientId: customEssId, ingredientName: "Lavanda", quantityPerUnit: 35)]

        var repeated = SaleWorkflowMachine.repeating(order: priorOrder, storedSlices: slices, formula: formula)
        #expect(repeated.step == .customerAndPrice)
        #expect(repeated.customerName == "Mariana")
        #expect(repeated.quantity == 3)
        #expect(repeated.unitPrice == 115)
        #expect(repeated.slotOverrides[.essence] == customEssId)
        #expect(!repeated.alreadyDelivered)
        repeated.back()
        #expect(repeated.step == .customize)
    }

    @Test("WeeklyRitualMachine steps through 3 stages and summarizes the last 7 days")
    func weeklyRitualSummaryAndSteps() {
        let now = Date()
        let cal = Calendar.current
        let twoDaysAgo = cal.date(byAdding: .day, value: -2, to: now)!
        let tenDaysAgo = cal.date(byAdding: .day, value: -10, to: now)!

        let orders = [
            OrderSnapshot(id: UUID(), customerName: "Ana", productName: "Home Spray", quantity: 2, unitCost: 40, unitSalePrice: 110, paymentFeePercentage: 0, status: .delivered, orderedAt: twoDaysAgo, deliveredAt: twoDaysAgo),
            OrderSnapshot(id: UUID(), customerName: "Bia", productName: "Perfume", quantity: 1, unitCost: 30, unitSalePrice: 150, paymentFeePercentage: 0, status: .delivered, orderedAt: tenDaysAgo, deliveredAt: tenDaysAgo)
        ]
        let purchases = [
            PurchaseSnapshot(id: UUID(), ingredientId: UUID(), ingredientName: "Frasco", category: .bottle, totalCost: 90, purchasedAt: twoDaysAgo)
        ]
        let expenses = [
            ExpenseSnapshot(id: UUID(), title: "Sacolas", category: .shippingSupplies, amount: 25, date: twoDaysAgo)
        ]

        let summary = WeeklyRitualMachine.summarizeWeek(
            endingAt: now,
            orders: orders,
            purchases: purchases,
            expenses: expenses
        )
        #expect(summary.ordersCount == 1)
        #expect(summary.unitsSold == 2)
        #expect(abs(summary.grossRevenue - 220) < 0.01)
        // Profit = (220 - 80) - 25 = 115
        #expect(abs(summary.netProfit - 115) < 0.01)
        #expect(abs(summary.purchasesTotal - 90) < 0.01)

        var ritual = WeeklyRitualMachine()
        #expect(ritual.step == .checkSales)
        ritual.next()
        #expect(ritual.step == .checkPurchasesAndExpenses)
        ritual.next()
        #expect(ritual.step == .summary)
        ritual.back()
        #expect(ritual.step == .checkPurchasesAndExpenses)
    }

    @Test("OnboardingWorkflowMachine calculates pack-to-unit costs and guides through 3 steps")
    func onboardingMachineTransitionsAndCost() {
        var machine = OnboardingWorkflowMachine(productType: .homeSpray)
        #expect(!machine.canAdvance())
        machine.productName = "Home Spray Lavanda"
        #expect(machine.canAdvance())
        machine.next()
        #expect(machine.step == .coreIngredients)

        // Starter alcohol: 1 L for R$ 35 -> 0.035/ml -> 210 ml = 7.35
        let alcohol = machine.draftIngredients.first { $0.category == .baseLiquid }
        #expect(alcohol != nil)
        #expect(abs((alcohol?.computedUnitCost ?? 0) - 0.035) < 0.0001)
        #expect(machine.costBreakdown.totalUnitCost > 25)

        machine.next()
        #expect(machine.step == .revealPrice)
        #expect(machine.pricingBreakdown.suggestedRetailPrice > machine.costBreakdown.totalUnitCost)

        machine.next()
        #expect(machine.step == .done)
    }

    @Test("ProductFormula persists optional external-storage imageData cleanly")
    @MainActor
    func formulaImageDataPersistence() throws {
        let schema = Schema([ProductFormula.self, FormulaItem.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
        let context = container.mainContext

        let sampleBytes = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02])
        let withPhoto = ProductFormula(name: "Perfume 50ml", productType: .perfume, imageData: sampleBytes)
        let withoutPhoto = ProductFormula(name: "Difusor 200ml", productType: .diffuser)
        context.insert(withPhoto)
        context.insert(withoutPhoto)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<ProductFormula>())
        #expect(fetched.first(where: { $0.name == "Perfume 50ml" })?.imageData == sampleBytes)
        #expect(fetched.first(where: { $0.name == "Difusor 200ml" })?.imageData == nil)
    }

    @Test("Numeric edge cases in VolumeSimulator and CollectionTracker never overflow")
    func numericEdgeCasesSafe() {
        let extremeVolume = VolumeSimulator.simulate(
            smallQty: 100,
            smallTotalPrice: 50,
            bulkQty: 1_000_000_000,
            bulkTotalPrice: 499_999_999.9,
            usagePerProduct: 0.0001,
            estimatedMonthlyProducts: 0.1
        )
        #expect(extremeVolume.productsToRecoverExtraCash >= 0)
        #expect(extremeVolume.monthsOfStockAtCurrentPace.isFinite)

        let zeroQtySim = VolumeSimulator.simulate(
            smallQty: 0,
            smallTotalPrice: 0,
            bulkQty: 0,
            bulkTotalPrice: 0,
            usagePerProduct: 0,
            estimatedMonthlyProducts: 0
        )
        #expect(zeroQtySim.productsToRecoverExtraCash == 0)
        #expect(zeroQtySim.verdict == .notWorthIt)

        let col = CollectionSnapshot(id: UUID(), name: "Coleção Extremo", plannedUnits: 10, extraInvestmentCost: 1_000_000_000_000, targetUnitPrice: 0)
        let progress = CollectionTracker.progress(for: col, orders: [], purchases: [], readyStock: [])
        #expect(progress.unitsNeededToBreakEven >= 0)
        #expect(progress.progressRatio == 0)
    }

    @Test("ShelfAdvisor handles duplicate ingredient IDs safely")
    func shelfAdvisorDuplicateIdsSafe() {
        let dupId = UUID()
        let ing1 = IngredientSnapshot(id: dupId, name: "Essência Floral A", category: .essence, unit: .milliliter, stockQuantity: 100, minimumStock: 20, averageUnitCost: 0.5)
        let ing2 = IngredientSnapshot(id: dupId, name: "Essência Floral B", category: .essence, unit: .milliliter, stockQuantity: 200, minimumStock: 20, averageUnitCost: 0.6)
        let formula = FormulaSnapshot(
            id: UUID(),
            name: "Spray Teste",
            productType: .homeSpray,
            items: [
                FormulaItemSnapshot(id: UUID(), ingredientId: dupId, ingredientName: "Essência Floral A", slotRole: .essence, quantity: 20)
            ]
        )
        let ideas = ShelfAdvisor.generateCraftIdeas(formulas: [formula], ingredients: [ing1, ing2])
        #expect(!ideas.isEmpty)
        #expect(ideas[0].maxBuildableUnits == 5)
    }
}
