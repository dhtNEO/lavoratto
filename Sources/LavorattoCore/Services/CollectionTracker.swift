import Foundation

public struct CollectionProgress: Sendable, Equatable {
    public let collectionId: UUID
    public let totalInvestment: Double
    public let revenueAfterFees: Double
    public let unitsSold: Int
    public let remainingToBreakEven: Double
    public let unitsNeededToBreakEven: Int
    public let progressRatio: Double
    public let netProfit: Double
    public let isPaidOff: Bool
    public let statusHeadline: String

    public init(
        collectionId: UUID,
        totalInvestment: Double,
        revenueAfterFees: Double,
        unitsSold: Int,
        remainingToBreakEven: Double,
        unitsNeededToBreakEven: Int,
        progressRatio: Double,
        netProfit: Double,
        isPaidOff: Bool,
        statusHeadline: String
    ) {
        self.collectionId = collectionId
        self.totalInvestment = totalInvestment
        self.revenueAfterFees = revenueAfterFees
        self.unitsSold = unitsSold
        self.remainingToBreakEven = remainingToBreakEven
        self.unitsNeededToBreakEven = unitsNeededToBreakEven
        self.progressRatio = progressRatio
        self.netProfit = netProfit
        self.isPaidOff = isPaidOff
        self.statusHeadline = statusHeadline
    }
}

public enum CollectionTracker: Sendable {
    public static func progress(
        for collection: CollectionSnapshot,
        orders: [OrderSnapshot],
        purchases: [PurchaseSnapshot],
        readyStock: [ReadyStockSnapshot]
    ) -> CollectionProgress {
        let linkedOrders = orders.filter { $0.collectionId == collection.id && $0.status == .delivered }
        let linkedPurchases = purchases.filter { $0.collectionId == collection.id }
        let linkedReady = readyStock.filter { $0.collectionId == collection.id }

        let dedicatedPurchasesTotal = linkedPurchases.reduce(0.0) { $0 + max(0, $1.totalCost) }
        let orderCOGS = linkedOrders.reduce(0.0) { $0 + $1.totalCOGS }
        let readyIdleCost = linkedReady.reduce(0.0) { $0 + $1.totalIdleCost }

        // Combine dedicated purchases/extras with ingredient COGS of items produced when not already covered
        let materialInvestment = max(dedicatedPurchasesTotal, orderCOGS + readyIdleCost)
        let totalInvestment = max(0, collection.extraInvestmentCost) + materialInvestment

        let revenueAfterFees = linkedOrders.reduce(0.0) { $0 + $1.netRevenueAfterFees }
        let unitsSold = linkedOrders.reduce(0) { $0 + max(0, $1.quantity) }

        let netProfit = revenueAfterFees - totalInvestment
        let remaining = max(0, totalInvestment - revenueAfterFees)
        let isPaidOff = totalInvestment > 0 ? revenueAfterFees >= totalInvestment : revenueAfterFees > 0

        let referenceUnitPrice: Double
        if unitsSold > 0 && revenueAfterFees > 0 {
            referenceUnitPrice = revenueAfterFees / Double(unitsSold)
        } else {
            referenceUnitPrice = max(1, collection.targetUnitPrice * 0.96)
        }

        let unitsNeeded: Int
        if remaining > 0.01 {
            let raw = remaining / max(1, referenceUnitPrice)
            unitsNeeded = (raw.isFinite && raw > 0) ? Int(min(Double(Int.max / 2), ceil(raw))) : 0
        } else {
            unitsNeeded = 0
        }
        let ratio: Double
        if totalInvestment > 0 {
            ratio = min(1.0, max(0.0, revenueAfterFees / totalInvestment))
        } else {
            ratio = revenueAfterFees > 0 ? 1.0 : 0.0
        }

        let headline: String
        if totalInvestment <= 0 && revenueAfterFees <= 0 {
            headline = "Coleção pronta para receber suas primeiras criações"
        } else if isPaidOff {
            headline = "Coleção paga! Já rendeu lucro líquido ✨"
        } else if unitsNeeded == 1 {
            headline = "Falta apenas 1 venda para pagar a coleção!"
        } else {
            headline = "Faltam \(unitsNeeded) vendas para pagar a coleção — depois é lucro puro"
        }

        return CollectionProgress(
            collectionId: collection.id,
            totalInvestment: totalInvestment,
            revenueAfterFees: revenueAfterFees,
            unitsSold: unitsSold,
            remainingToBreakEven: remaining,
            unitsNeededToBreakEven: unitsNeeded,
            progressRatio: ratio,
            netProfit: netProfit,
            isPaidOff: isPaidOff,
            statusHeadline: headline
        )
    }
}
