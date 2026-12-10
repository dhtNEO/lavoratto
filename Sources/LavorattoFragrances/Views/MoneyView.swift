import AppKit
import Charts
import LavorattoCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct MoneyView: View {
    @Environment(\.modelContext) private var context

    let orders: [OrderRecord]
    let purchases: [PurchaseRecord]
    let expenses: [ExpenseRecord]
    let sampleUsages: [SampleUsageRecord]
    let ingredients: [Ingredient]
    let readyStock: [ReadyStockItem]
    let formulas: [ProductFormula]
    let collections: [ProductCollection]
    let settings: SettingsSnapshot
    let onOpenCustomers: () -> Void
    let onRepeatOrder: (OrderRecord) -> Void

    @State private var selectedMonth: Date = Date()
    @State private var showQuickExpense = false
    @State private var editingOrder: OrderRecord?
    @State private var editingPurchase: PurchaseRecord?
    @State private var exportMessage: String?

    private var orderSnapshots: [OrderSnapshot] { orders.map { $0.snapshot() } }
    private var purchaseSnapshots: [PurchaseSnapshot] { purchases.map { $0.snapshot() } }
    private var expenseSnapshots: [ExpenseSnapshot] { expenses.map { $0.snapshot() } }
    private var sampleSnapshots: [SampleUsageSnapshot] { sampleUsages.map { $0.snapshot() } }

    private var summary: MonthlyFinancialSummary {
        FinancialCalculator.monthlySummary(
            month: selectedMonth,
            orders: orderSnapshots,
            purchases: purchaseSnapshots,
            expenses: expenseSnapshots,
            settings: settings,
            sampleUsages: sampleSnapshots
        )
    }

    private var monthOrders: [OrderRecord] {
        orders.filter {
            Calendar.current.isDate($0.deliveredAt ?? $0.orderedAt, equalTo: selectedMonth, toGranularity: .month)
        }
    }

    private var monthPurchases: [PurchaseRecord] {
        purchases.filter {
            Calendar.current.isDate($0.purchasedAt, equalTo: selectedMonth, toGranularity: .month)
        }
    }

    private var monthSampleUsages: [SampleUsageRecord] {
        sampleUsages.filter {
            Calendar.current.isDate($0.date, equalTo: selectedMonth, toGranularity: .month)
        }
    }

    private var monthExpenses: [ExpenseRecord] {
        expenses.filter {
            Calendar.current.isDate($0.date, equalTo: selectedMonth, toGranularity: .month)
        }
    }

    private var trendPoints: [MonthlyTrendPoint] {
        FinancialCalculator.sixMonthTrend(
            endingAt: selectedMonth,
            orders: orderSnapshots,
            purchases: purchaseSnapshots,
            expenses: expenseSnapshots,
            settings: settings,
            sampleUsages: sampleSnapshots
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                // Header
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Meu Dinheiro")
                            .font(AtelierTheme.editorialDisplay(28))
                            .foregroundStyle(AtelierTheme.inkPrimary)
                        Text("Sem termos complicados: o que entrou, seu lucro real e o que ficou livre no caixa.")
                            .font(.subheadline)
                            .foregroundStyle(AtelierTheme.inkSecondary)
                    }
                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            shiftMonth(-1)
                        } label: {
                            Image(systemName: "chevron.left")
                        }
                        .buttonStyle(AtelierQuietButtonStyle())

                        Text(AtelierFormat.monthYear(selectedMonth))
                            .font(.subheadline.weight(.medium))
                            .frame(minWidth: 135)

                        Button {
                            shiftMonth(1)
                        } label: {
                            Image(systemName: "chevron.right")
                        }
                        .buttonStyle(AtelierQuietButtonStyle())
                    }

                    Button("Exportar CSV") {
                        exportMonthCSV()
                    }
                    .buttonStyle(AtelierQuietButtonStyle())
                }

                if let exportMessage {
                    GentleNoteLine(
                        glyph: .sparkle,
                        message: exportMessage,
                        tint: AtelierTheme.positive,
                        background: AtelierTheme.positiveTint
                    )
                }

                // 3 Hero Numbers
                HStack(spacing: 24) {
                    QuietNumberBlock(
                        eyebrow: "ENTROU EM VENDAS",
                        value: AtelierFormat.brl(summary.grossRevenue),
                        detail: "\(summary.deliveredOrdersCount) venda(s) entregue(s)"
                    )
                    Divider().frame(height: 54).overlay(AtelierTheme.hairline)
                    QuietNumberBlock(
                        eyebrow: "LUCRO REAL",
                        value: AtelierFormat.brl(summary.salesNetProfit),
                        detail: "Já descontando insumos, taxas e despesas",
                        valueColor: summary.salesNetProfit >= 0 ? AtelierTheme.positive : AtelierTheme.gentleWarm
                    )
                    Divider().frame(height: 54).overlay(AtelierTheme.hairline)
                    QuietNumberBlock(
                        eyebrow: "LIVRE NO CAIXA",
                        value: AtelierFormat.brl(summary.freeCashFlow),
                        detail: "Após compras de \(AtelierFormat.brl(summary.inventoryPurchases))"
                    )
                }
                .quietCard(padding: 24)

                BotanicalDivider()

                if summary.profitInvestedInShelf > 1 {
                    GentleNoteLine(
                        glyph: .shelf,
                        message: "\(AtelierFormat.brl(summary.profitInvestedInShelf)) do seu lucro deste mês viraram insumos e embalagens na prateleira.",
                        tint: AtelierTheme.accent,
                        background: AtelierTheme.accentTint
                    )
                }

                // Quiet Creative Budget Line
                let allowance = max(1, summary.creativeBudgetAllowance)
                let ratio = min(1.0, summary.creativeBudgetUsed / allowance)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("VERBA CRIATIVA PARA NOVIDADES")
                            .microEyebrow()
                        Spacer()
                        Text("\(AtelierFormat.brl(summary.creativeBudgetUsed)) de \(AtelierFormat.brl(summary.creativeBudgetAllowance))")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AtelierTheme.inkSecondary)
                    }
                    ProgressView(value: ratio)
                        .tint(summary.creativeBudgetRemaining < 0 ? AtelierTheme.gentleWarm : AtelierTheme.accent)
                }
                .quietCard(padding: 18)

                // Orders & Expenses Side-by-Side
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("VENDAS DO MÊS")
                                .microEyebrow()
                            Spacer()
                            Button("Caderninho de Clientes →") {
                                onOpenCustomers()
                            }
                            .buttonStyle(.plain)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AtelierTheme.accent)
                        }

                        if monthOrders.isEmpty {
                            Text("Nenhuma venda registrada neste mês.")
                                .font(.subheadline)
                                .foregroundStyle(AtelierTheme.inkSecondary)
                                .padding(.vertical, 16)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(monthOrders) { order in
                                    let snap = order.snapshot()
                                    Button {
                                        editingOrder = order
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("\(order.customerName) · \(order.quantity)x \(order.productName)")
                                                    .font(.subheadline.weight(.medium))
                                                    .foregroundStyle(AtelierTheme.inkPrimary)
                                                    .lineLimit(1)
                                                Text("\(order.kind.displayName) · \(order.status.displayName) · Lucro \(AtelierFormat.brl(snap.netProfit))")
                                                    .font(.caption)
                                                    .foregroundStyle(AtelierTheme.inkSecondary)
                                            }
                                            Spacer()
                                            Text(AtelierFormat.brl(snap.grossAmount))
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(AtelierTheme.inkPrimary)
                                            Image(systemName: "chevron.right")
                                                .font(.caption2)
                                                .foregroundStyle(AtelierTheme.inkMuted)
                                        }
                                        .padding(.vertical, 10)
                                        .padding(.horizontal, 14)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    if order.id != monthOrders.last?.id {
                                        Divider().overlay(AtelierTheme.hairline)
                                    }
                                }
                            }
                            .quietCard(padding: 4)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("DESPESAS DO MÊS")
                                .microEyebrow()
                            Spacer()
                            Button("+ Anotar despesa") {
                                showQuickExpense = true
                            }
                            .buttonStyle(.plain)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AtelierTheme.accent)
                        }

                        if monthExpenses.isEmpty {
                            Text("Nenhuma despesa anotada neste mês.")
                                .font(.subheadline)
                                .foregroundStyle(AtelierTheme.inkSecondary)
                                .padding(.vertical, 16)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(monthExpenses) { exp in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(exp.title)
                                                .font(.subheadline.weight(.medium))
                                            Text("\(exp.category.displayName) · \(AtelierFormat.shortDate(exp.date))")
                                                .font(.caption)
                                                .foregroundStyle(AtelierTheme.inkSecondary)
                                        }
                                        Spacer()
                                        Text(AtelierFormat.brl(exp.amount))
                                            .font(.subheadline.weight(.medium))
                                        Button {
                                            context.delete(exp)
                                            try? context.save()
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.caption2)
                                                .foregroundStyle(AtelierTheme.inkMuted)
                                        }
                                        .buttonStyle(.plain)
                                        .padding(.leading, 6)
                                    }
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 14)

                                    if exp.id != monthExpenses.last?.id {
                                        Divider().overlay(AtelierTheme.hairline)
                                    }
                                }
                            }
                            .quietCard(padding: 4)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Progressive Disclosure: Purchases (with Edit/Cancel Reversal) & Sample/Gift Usages
                DisclosureGroup("Compras na prateleira deste mês (\(monthPurchases.count))") {
                    if monthPurchases.isEmpty {
                        Text("Nenhuma compra lançada neste mês.")
                            .font(.subheadline)
                            .foregroundStyle(AtelierTheme.inkSecondary)
                            .padding(.top, 10)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(monthPurchases) { purchase in
                                Button {
                                    editingPurchase = purchase
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(purchase.ingredientName)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(AtelierTheme.inkPrimary)
                                            Text("\(AtelierFormat.shortDate(purchase.purchasedAt))\(purchase.isNoveltySpend ? " · Novidade" : "")")
                                                .font(.caption)
                                                .foregroundStyle(AtelierTheme.inkSecondary)
                                        }
                                        Spacer()
                                        Text(AtelierFormat.brl(purchase.totalCost))
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(AtelierTheme.inkPrimary)
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundStyle(AtelierTheme.inkMuted)
                                    }
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 6)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if purchase.id != monthPurchases.last?.id {
                                    Divider().overlay(AtelierTheme.hairline)
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(AtelierTheme.inkSecondary)
                .quietCard(padding: 18)

                DisclosureGroup("Testes, amostras e brindes do mês — \(AtelierFormat.brl(summary.samplesAndGiftsCost))") {
                    if monthSampleUsages.isEmpty {
                        Text("Nenhum uso para teste ou brinde anotado neste mês.")
                            .font(.subheadline)
                            .foregroundStyle(AtelierTheme.inkSecondary)
                            .padding(.top, 10)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(monthSampleUsages) { usage in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(usage.ingredientName) (\(AtelierFormat.quantity(usage.quantityUsed, unit: usage.unit)))")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(AtelierTheme.inkPrimary)
                                        Text("\(usage.reason.displayName) · \(AtelierFormat.shortDate(usage.date))\(usage.notes.isEmpty ? "" : " · \(usage.notes)")")
                                            .font(.caption)
                                            .foregroundStyle(AtelierTheme.inkSecondary)
                                    }
                                    Spacer()
                                    Text(AtelierFormat.brl(usage.estimatedCost))
                                        .font(.subheadline.weight(.medium))
                                    Button {
                                        AtelierStoreActions.cancelSampleUsage(
                                            context: context,
                                            record: usage,
                                            allIngredients: ingredients
                                        )
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.caption2)
                                            .foregroundStyle(AtelierTheme.inkMuted)
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.leading, 6)
                                    .help("Desfazer e devolver ao estoque")
                                }
                                .padding(.vertical, 10)

                                if usage.id != monthSampleUsages.last?.id {
                                    Divider().overlay(AtelierTheme.hairline)
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(AtelierTheme.inkSecondary)
                .quietCard(padding: 18)

                // Progressive Disclosure for 6-month chart
                DisclosureGroup("Ver evolução dos últimos 6 meses") {
                    Chart(trendPoints) { point in
                        BarMark(
                            x: .value("Mês", point.label),
                            y: .value("Entrou", point.revenue)
                        )
                        .position(by: .value("Tipo", "Vendas"))
                        .foregroundStyle(AtelierTheme.accent)

                        BarMark(
                            x: .value("Mês", point.label),
                            y: .value("Lucro", point.salesProfit)
                        )
                        .position(by: .value("Tipo", "Lucro"))
                        .foregroundStyle(AtelierTheme.positive)
                    }
                    .chartForegroundStyleScale([
                        "Vendas": AtelierTheme.accent,
                        "Lucro": AtelierTheme.positive
                    ])
                    .frame(height: 190)
                    .padding(.top, 14)
                }
                .font(.subheadline)
                .foregroundStyle(AtelierTheme.inkSecondary)
                .quietCard(padding: 18)
            }
            .frame(maxWidth: 880, alignment: .leading)
            .padding(.horizontal, 36)
            .padding(.vertical, 30)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Dinheiro")
        .sheet(isPresented: $showQuickExpense) {
            QuickExpenseSheet(defaultDate: selectedMonth)
        }
        .sheet(item: $editingOrder) { order in
            EditOrderSheet(
                order: order,
                allIngredients: ingredients,
                readyStockItems: readyStock,
                allFormulas: formulas,
                onRepeatOrder: onRepeatOrder
            )
        }
        .sheet(item: $editingPurchase) { purchase in
            EditPurchaseSheet(
                purchase: purchase,
                collections: collections,
                allIngredients: ingredients
            )
        }
    }

    private func shiftMonth(_ delta: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: delta, to: selectedMonth) {
            selectedMonth = updated
        }
    }

    private func exportMonthCSV() {
        let csv = ExportService.monthlyFinanceCSV(
            summary: summary,
            orders: orderSnapshots,
            expenses: expenseSnapshots
        )
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "dinheiro-lavoratto.csv"
        if panel.runModal() == .OK, let url = panel.url {
            try? csv.write(to: url, atomically: true, encoding: .utf8)
            exportMessage = "Relatório salvo em \(url.lastPathComponent)."
        }
    }
}
