import Foundation

public struct MonthlyFinancialSummary: Sendable, Equatable {
    public let month: Date
    public let grossRevenue: Double
    public let discounts: Double
    public let paymentFees: Double
    public let costOfGoodsSold: Double
    public let operatingExpenses: Double
    public let inventoryPurchases: Double
    public let noveltyPurchases: Double
    public let samplesAndGiftsCost: Double
    public let salesNetProfit: Double
    public let freeCashFlow: Double
    public let profitInvestedInShelf: Double
    public let madeToOrderRevenue: Double
    public let readyStockRevenue: Double
    public let clearanceRevenue: Double
    public let creativeBudgetAllowance: Double
    public let creativeBudgetUsed: Double
    public let creativeBudgetRemaining: Double
    public let deliveredOrdersCount: Int

    public init(
        month: Date,
        grossRevenue: Double,
        discounts: Double,
        paymentFees: Double,
        costOfGoodsSold: Double,
        operatingExpenses: Double,
        inventoryPurchases: Double,
        noveltyPurchases: Double,
        samplesAndGiftsCost: Double = 0,
        salesNetProfit: Double,
        freeCashFlow: Double,
        profitInvestedInShelf: Double,
        madeToOrderRevenue: Double,
        readyStockRevenue: Double,
        clearanceRevenue: Double,
        creativeBudgetAllowance: Double,
        creativeBudgetUsed: Double,
        creativeBudgetRemaining: Double,
        deliveredOrdersCount: Int
    ) {
        self.month = month
        self.grossRevenue = grossRevenue
        self.discounts = discounts
        self.paymentFees = paymentFees
        self.costOfGoodsSold = costOfGoodsSold
        self.operatingExpenses = operatingExpenses
        self.inventoryPurchases = inventoryPurchases
        self.noveltyPurchases = noveltyPurchases
        self.samplesAndGiftsCost = samplesAndGiftsCost
        self.salesNetProfit = salesNetProfit
        self.freeCashFlow = freeCashFlow
        self.profitInvestedInShelf = profitInvestedInShelf
        self.madeToOrderRevenue = madeToOrderRevenue
        self.readyStockRevenue = readyStockRevenue
        self.clearanceRevenue = clearanceRevenue
        self.creativeBudgetAllowance = creativeBudgetAllowance
        self.creativeBudgetUsed = creativeBudgetUsed
        self.creativeBudgetRemaining = creativeBudgetRemaining
        self.deliveredOrdersCount = deliveredOrdersCount
    }
}

public struct MonthlyTrendPoint: Identifiable, Sendable, Equatable {
    public let id: Date
    public let month: Date
    public let label: String
    public let revenue: Double
    public let salesProfit: Double
    public let shelfPurchases: Double

    public init(month: Date, label: String, revenue: Double, salesProfit: Double, shelfPurchases: Double) {
        self.id = month
        self.month = month
        self.label = label
        self.revenue = revenue
        self.salesProfit = salesProfit
        self.shelfPurchases = shelfPurchases
    }
}

public enum FinancialCalculator: Sendable {
    public static func monthlySummary(
        month: Date,
        orders: [OrderSnapshot],
        purchases: [PurchaseSnapshot],
        expenses: [ExpenseSnapshot],
        settings: SettingsSnapshot,
        sampleUsages: [SampleUsageSnapshot] = []
    ) -> MonthlyFinancialSummary {
        let calendar = Calendar.current

        let deliveredOrders = orders.filter { order in
            order.status == .delivered && calendar.isDate(order.effectiveDate, equalTo: month, toGranularity: .month)
        }
        let monthPurchases = purchases.filter {
            calendar.isDate($0.purchasedAt, equalTo: month, toGranularity: .month)
        }
        let monthExpenses = expenses.filter {
            calendar.isDate($0.date, equalTo: month, toGranularity: .month)
        }
        let monthSamples = sampleUsages.filter {
            calendar.isDate($0.date, equalTo: month, toGranularity: .month)
        }

        let grossBeforeDiscount = deliveredOrders.reduce(0.0) {
            $0 + Double(max(0, $1.quantity)) * max(0, $1.unitSalePrice)
        }
        let discounts = deliveredOrders.reduce(0.0) { $0 + max(0, $1.discountAmount) }
        let grossRevenue = max(0, grossBeforeDiscount - discounts)
        let paymentFees = deliveredOrders.reduce(0.0) { $0 + $1.feeAmount }
        let cogs = deliveredOrders.reduce(0.0) { $0 + $1.totalCOGS }
        let operatingExpenses = monthExpenses.reduce(0.0) { $0 + max(0, $1.amount) }
        let samplesCost = monthSamples.reduce(0.0) { $0 + max(0, $1.estimatedCost) }

        let inventoryPurchases = monthPurchases.reduce(0.0) { $0 + max(0, $1.totalCost) }
        let noveltyPurchases = monthPurchases.filter { $0.isNoveltySpend }.reduce(0.0) { $0 + max(0, $1.totalCost) }

        let salesNetProfit = (grossRevenue - paymentFees) - cogs - operatingExpenses
        let freeCashFlow = (grossRevenue - paymentFees) - operatingExpenses - inventoryPurchases
        let profitInvestedInShelf = max(0, salesNetProfit - freeCashFlow)

        let madeToOrderRevenue = deliveredOrders.filter { $0.kind == .madeToOrder }.reduce(0.0) { $0 + $1.grossAmount }
        let readyStockRevenue = deliveredOrders.filter { $0.kind == .readyStock }.reduce(0.0) { $0 + $1.grossAmount }
        let clearanceRevenue = deliveredOrders.filter { $0.kind == .clearance }.reduce(0.0) { $0 + $1.grossAmount }

        let creativeAllowance: Double
        switch settings.creativeBudgetMode {
        case .percentageOfProfit:
            creativeAllowance = max(0, salesNetProfit) * (max(0, settings.creativeBudgetValue) / 100.0)
        case .fixedMonthly:
            creativeAllowance = max(0, settings.creativeBudgetValue)
        }

        let creativeRemaining = creativeAllowance - noveltyPurchases

        return MonthlyFinancialSummary(
            month: month,
            grossRevenue: grossRevenue,
            discounts: discounts,
            paymentFees: paymentFees,
            costOfGoodsSold: cogs,
            operatingExpenses: operatingExpenses,
            inventoryPurchases: inventoryPurchases,
            noveltyPurchases: noveltyPurchases,
            samplesAndGiftsCost: samplesCost,
            salesNetProfit: salesNetProfit,
            freeCashFlow: freeCashFlow,
            profitInvestedInShelf: profitInvestedInShelf,
            madeToOrderRevenue: madeToOrderRevenue,
            readyStockRevenue: readyStockRevenue,
            clearanceRevenue: clearanceRevenue,
            creativeBudgetAllowance: creativeAllowance,
            creativeBudgetUsed: noveltyPurchases,
            creativeBudgetRemaining: creativeRemaining,
            deliveredOrdersCount: deliveredOrders.count
        )
    }

    public static func sixMonthTrend(
        endingAt referenceMonth: Date,
        orders: [OrderSnapshot],
        purchases: [PurchaseSnapshot],
        expenses: [ExpenseSnapshot],
        settings: SettingsSnapshot,
        sampleUsages: [SampleUsageSnapshot] = []
    ) -> [MonthlyTrendPoint] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "MMM"

        return (0..<6).reversed().compactMap { offset in
            guard let targetDate = calendar.date(byAdding: .month, value: -offset, to: referenceMonth) else {
                return nil
            }
            let summary = monthlySummary(
                month: targetDate,
                orders: orders,
                purchases: purchases,
                expenses: expenses,
                settings: settings,
                sampleUsages: sampleUsages
            )
            let label = formatter.string(from: targetDate).capitalized
            return MonthlyTrendPoint(
                month: targetDate,
                label: label,
                revenue: summary.grossRevenue,
                salesProfit: max(0, summary.salesNetProfit),
                shelfPurchases: summary.inventoryPurchases
            )
        }
    }
}
