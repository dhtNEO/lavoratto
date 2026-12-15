import Foundation
import LavorattoCore
import SwiftData

@MainActor
enum AtelierStoreActions {
    static func registerPurchase(
        context: ModelContext,
        ingredient: Ingredient,
        packQuantity: Double,
        packUnit: PurchasePackUnit,
        totalCost: Double,
        supplierName: String,
        purchasedAt: Date,
        isNoveltySpend: Bool,
        collectionId: UUID?,
        notes: String = ""
    ) {
        let baseAdded = packUnit.toBaseQuantity(packQuantity)
        guard baseAdded > 0 else { return }

        let newAverageCost = PricingEngine.weightedAverageCost(
            currentStock: ingredient.stockQuantity,
            currentAvgCost: ingredient.averageUnitCost,
            addedQuantity: baseAdded,
            purchaseTotalCost: totalCost
        )
        let unitCostInBase = max(0, totalCost) / baseAdded

        ingredient.stockQuantity += baseAdded
        ingredient.averageUnitCost = newAverageCost
        ingredient.lastPurchasedAt = purchasedAt
        if !supplierName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ingredient.supplierName = supplierName
        }
        if isNoveltySpend {
            ingredient.isNoveltyPurchase = true
        }

        let record = PurchaseRecord(
            ingredientId: ingredient.id,
            ingredientName: ingredient.name,
            category: ingredient.category,
            packQuantity: packQuantity,
            packUnit: packUnit,
            baseQuantityAdded: baseAdded,
            totalCost: max(0, totalCost),
            unitCostInBase: unitCostInBase,
            supplierName: supplierName,
            purchasedAt: purchasedAt,
            isNoveltySpend: isNoveltySpend,
            collectionId: collectionId,
            notes: notes
        )
        context.insert(record)
        try? context.save()
    }

    static func deductIngredients(
        usageSlices: [IngredientUsageSlice],
        quantity: Int,
        allIngredients: [Ingredient],
        at date: Date = Date()
    ) {
        let qty = max(1, quantity)
        let byId = Dictionary(allIngredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for slice in usageSlices {
            guard let ingredient = byId[slice.ingredientId] else { continue }
            let totalUsed = slice.quantityPerUnit * Double(qty)
            ingredient.stockQuantity = max(0, ingredient.stockQuantity - totalUsed)
            ingredient.lastUsedAt = date
            ingredient.usageCount += qty
            ingredient.totalUsedUnits += totalUsed
        }
    }

    static func restoreIngredients(
        usageSlices: [IngredientUsageSlice],
        quantity: Int,
        allIngredients: [Ingredient]
    ) {
        let qty = max(1, quantity)
        let byId = Dictionary(allIngredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for slice in usageSlices {
            guard let ingredient = byId[slice.ingredientId] else { continue }
            let totalRestored = slice.quantityPerUnit * Double(qty)
            ingredient.stockQuantity += totalRestored
            ingredient.usageCount = max(0, ingredient.usageCount - qty)
            ingredient.totalUsedUnits = max(0, ingredient.totalUsedUnits - totalRestored)
        }
    }

    static func createMadeToOrder(
        context: ModelContext,
        customerName: String,
        productName: String,
        customizationSummary: String,
        formulaId: UUID?,
        collectionId: UUID?,
        quantity: Int,
        unitCost: Double,
        unitSalePrice: Double,
        discountAmount: Double,
        paymentFeePercentage: Double,
        channel: SalesChannel,
        status: OrderStatus,
        usageSlices: [IngredientUsageSlice],
        allIngredients: [Ingredient],
        notes: String = ""
    ) {
        let shouldDeduct = status != .quote
        let now = Date()
        if shouldDeduct {
            deductIngredients(usageSlices: usageSlices, quantity: quantity, allIngredients: allIngredients, at: now)
        }

        let encodedJSON = (try? String(data: JSONEncoder().encode(usageSlices), encoding: .utf8)) ?? "[]"

        let order = OrderRecord(
            customerName: customerName.isEmpty ? "Cliente Lavoratto" : customerName,
            productName: productName,
            customizationSummary: customizationSummary,
            formulaId: formulaId,
            collectionId: collectionId,
            quantity: max(1, quantity),
            unitCost: max(0, unitCost),
            unitSalePrice: max(0, unitSalePrice),
            discountAmount: max(0, discountAmount),
            paymentFeePercentage: max(0, paymentFeePercentage),
            channel: channel,
            kind: .madeToOrder,
            status: status,
            orderedAt: now,
            deliveredAt: status == .delivered ? now : nil,
            inventoryDeducted: shouldDeduct,
            usedIngredientSummaryJSON: encodedJSON,
            notes: notes
        )
        context.insert(order)
        try? context.save()
    }

    static func produceReadyStock(
        context: ModelContext,
        productName: String,
        customizationSummary: String,
        productType: ProductType,
        formulaId: UUID?,
        collectionId: UUID?,
        quantity: Int,
        unitCost: Double,
        regularSalePrice: Double,
        usageSlices: [IngredientUsageSlice],
        allIngredients: [Ingredient],
        notes: String = ""
    ) {
        let now = Date()
        deductIngredients(usageSlices: usageSlices, quantity: quantity, allIngredients: allIngredients, at: now)

        let readyItem = ReadyStockItem(
            productName: productName,
            customizationSummary: customizationSummary,
            productType: productType,
            formulaId: formulaId,
            collectionId: collectionId,
            quantityAvailable: max(1, quantity),
            unitCost: max(0, unitCost),
            regularSalePrice: max(0, regularSalePrice),
            producedAt: now,
            notes: notes
        )
        context.insert(readyItem)
        try? context.save()
    }

    static func sellReadyStockItem(
        context: ModelContext,
        item: ReadyStockItem,
        customerName: String,
        quantity: Int,
        unitSalePrice: Double,
        discountAmount: Double,
        paymentFeePercentage: Double,
        channel: SalesChannel,
        kind: OrderKind,
        status: OrderStatus = .delivered,
        notes: String = ""
    ) {
        let soldQty = max(1, min(quantity, item.quantityAvailable))
        let now = Date()
        let shouldDeduct = status != .quote
        if shouldDeduct {
            item.quantityAvailable = max(0, item.quantityAvailable - soldQty)
        }

        let order = OrderRecord(
            customerName: customerName.isEmpty ? "Cliente Lavoratto" : customerName,
            productName: item.productName,
            customizationSummary: item.customizationSummary,
            formulaId: item.formulaId,
            readyStockItemId: item.id,
            collectionId: item.collectionId,
            quantity: soldQty,
            unitCost: item.unitCost,
            unitSalePrice: max(0, unitSalePrice),
            discountAmount: max(0, discountAmount),
            paymentFeePercentage: max(0, paymentFeePercentage),
            channel: channel,
            kind: kind,
            status: status,
            orderedAt: now,
            deliveredAt: status == .delivered ? now : nil,
            inventoryDeducted: shouldDeduct,
            notes: notes
        )
        context.insert(order)
        try? context.save()
    }

    static func advanceOrderStatus(
        context: ModelContext,
        order: OrderRecord,
        to newStatus: OrderStatus,
        allIngredients: [Ingredient],
        readyStockItems: [ReadyStockItem]
    ) {
        let now = Date()
        if !order.inventoryDeducted && newStatus != .quote {
            if order.kind == .madeToOrder,
               let data = order.usedIngredientSummaryJSON.data(using: .utf8),
               let slices = try? JSONDecoder().decode([IngredientUsageSlice].self, from: data) {
                deductIngredients(usageSlices: slices, quantity: order.quantity, allIngredients: allIngredients, at: now)
            } else if let readyId = order.readyStockItemId,
                      let ready = readyStockItems.first(where: { $0.id == readyId }) {
                ready.quantityAvailable = max(0, ready.quantityAvailable - order.quantity)
            }
            order.inventoryDeducted = true
        }
        order.status = newStatus
        if newStatus == .delivered {
            order.deliveredAt = order.deliveredAt ?? now
        }
        try? context.save()
    }

    private static func resolvedSlices(for order: OrderRecord, allFormulas: [ProductFormula]) -> [IngredientUsageSlice] {
        if let data = order.usedIngredientSummaryJSON.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([IngredientUsageSlice].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        if let formulaId = order.formulaId,
           let formula = allFormulas.first(where: { $0.id == formulaId }) {
            return formula.items.map {
                IngredientUsageSlice(ingredientId: $0.ingredientId, ingredientName: $0.ingredientName, quantityPerUnit: $0.quantity)
            }
        }
        return []
    }

    static func cancelOrder(
        context: ModelContext,
        order: OrderRecord,
        allIngredients: [Ingredient],
        readyStockItems: [ReadyStockItem],
        allFormulas: [ProductFormula]
    ) {
        if order.inventoryDeducted {
            if order.kind == .madeToOrder {
                let slices = resolvedSlices(for: order, allFormulas: allFormulas)
                restoreIngredients(usageSlices: slices, quantity: order.quantity, allIngredients: allIngredients)
            } else if let readyId = order.readyStockItemId,
                      let ready = readyStockItems.first(where: { $0.id == readyId }) {
                ready.quantityAvailable += max(0, order.quantity)
            }
        }
        context.delete(order)
        try? context.save()
    }

    static func updateOrder(
        context: ModelContext,
        order: OrderRecord,
        customerName: String,
        quantity: Int,
        unitSalePrice: Double,
        discountAmount: Double,
        paymentFeePercentage: Double,
        channel: SalesChannel,
        status: OrderStatus,
        allIngredients: [Ingredient],
        readyStockItems: [ReadyStockItem],
        allFormulas: [ProductFormula]
    ) {
        let now = Date()
        let safeQty = max(1, quantity)
        let shouldDeduct = status != .quote
        let delta = InventoryReversalEngine.orderStockDelta(
            oldQuantity: order.quantity,
            oldDeducted: order.inventoryDeducted,
            newQuantity: safeQty,
            newShouldDeduct: shouldDeduct
        )

        if delta != 0 {
            if order.kind == .madeToOrder {
                let slices = resolvedSlices(for: order, allFormulas: allFormulas)
                if delta > 0 {
                    deductIngredients(usageSlices: slices, quantity: delta, allIngredients: allIngredients, at: now)
                } else {
                    restoreIngredients(usageSlices: slices, quantity: -delta, allIngredients: allIngredients)
                }
            } else if let readyId = order.readyStockItemId,
                      let ready = readyStockItems.first(where: { $0.id == readyId }) {
                ready.quantityAvailable = max(0, ready.quantityAvailable - delta)
            }
        }

        order.customerName = customerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Cliente Lavoratto" : customerName
        order.quantity = safeQty
        order.unitSalePrice = max(0, unitSalePrice)
        order.discountAmount = max(0, discountAmount)
        order.paymentFeePercentage = max(0, paymentFeePercentage)
        order.channel = channel
        order.status = status
        order.inventoryDeducted = shouldDeduct
        if status == .delivered {
            order.deliveredAt = order.deliveredAt ?? now
        } else {
            order.deliveredAt = nil
        }
        try? context.save()
    }

    static func cancelPurchase(
        context: ModelContext,
        purchase: PurchaseRecord,
        allIngredients: [Ingredient]
    ) {
        if let ingredient = allIngredients.first(where: { $0.id == purchase.ingredientId }) {
            let reversed = InventoryReversalEngine.reversePurchase(
                currentStock: ingredient.stockQuantity,
                currentAvgCost: ingredient.averageUnitCost,
                removedBaseQuantity: purchase.baseQuantityAdded,
                removedTotalCost: purchase.totalCost
            )
            ingredient.stockQuantity = reversed.newStock
            ingredient.averageUnitCost = reversed.newAverageUnitCost
        }
        context.delete(purchase)
        try? context.save()
    }

    static func updatePurchase(
        context: ModelContext,
        purchase: PurchaseRecord,
        packQuantity: Double,
        packUnit: PurchasePackUnit,
        totalCost: Double,
        supplierName: String,
        purchasedAt: Date,
        isNoveltySpend: Bool,
        collectionId: UUID?,
        allIngredients: [Ingredient]
    ) {
        let newBaseAdded = packUnit.toBaseQuantity(packQuantity)
        guard newBaseAdded > 0 else { return }

        if let ingredient = allIngredients.first(where: { $0.id == purchase.ingredientId }) {
            let adjusted = InventoryReversalEngine.adjustPurchase(
                currentStock: ingredient.stockQuantity,
                currentAvgCost: ingredient.averageUnitCost,
                oldBaseQuantity: purchase.baseQuantityAdded,
                oldTotalCost: purchase.totalCost,
                newBaseQuantity: newBaseAdded,
                newTotalCost: totalCost
            )
            ingredient.stockQuantity = adjusted.newStock
            ingredient.averageUnitCost = adjusted.newAverageUnitCost
            if !supplierName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ingredient.supplierName = supplierName
            }
        }

        purchase.packQuantity = packQuantity
        purchase.packUnit = packUnit
        purchase.baseQuantityAdded = newBaseAdded
        purchase.totalCost = max(0, totalCost)
        purchase.unitCostInBase = max(0, totalCost) / newBaseAdded
        purchase.supplierName = supplierName
        purchase.purchasedAt = purchasedAt
        purchase.isNoveltySpend = isNoveltySpend
        purchase.collectionId = collectionId
        try? context.save()
    }

    static func recordSampleOrGiftUsage(
        context: ModelContext,
        ingredient: Ingredient,
        quantityUsed: Double,
        reason: SampleUsageReason,
        notes: String = ""
    ) {
        let safeQty = max(0, quantityUsed)
        guard safeQty > 0 else { return }
        let estimatedCost = safeQty * max(0, ingredient.averageUnitCost)
        let now = Date()

        ingredient.stockQuantity = max(0, ingredient.stockQuantity - safeQty)
        ingredient.lastUsedAt = now

        let record = SampleUsageRecord(
            ingredientId: ingredient.id,
            ingredientName: ingredient.name,
            unit: ingredient.unit,
            quantityUsed: safeQty,
            estimatedCost: estimatedCost,
            reason: reason,
            date: now,
            notes: notes
        )
        context.insert(record)
        try? context.save()
    }

    static func cancelSampleUsage(
        context: ModelContext,
        record: SampleUsageRecord,
        allIngredients: [Ingredient]
    ) {
        if let ingredient = allIngredients.first(where: { $0.id == record.ingredientId }) {
            ingredient.stockQuantity += max(0, record.quantityUsed)
        }
        context.delete(record)
        try? context.save()
    }
}
