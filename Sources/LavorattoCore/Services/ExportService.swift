import Foundation

public enum ExportService: Sendable {
    public static func whatsappQuoteText(
        productName: String,
        customizationSummary: String,
        quantity: Int,
        unitPrice: Double,
        totalPrice: Double,
        atelierName: String = "Lavoratto Fragrances"
    ) -> String {
        let unitBRL = formatBRL(unitPrice)
        let totalBRL = formatBRL(totalPrice)
        var lines: [String] = [
            "✨ *Orçamento — \(atelierName)* ✨",
            "",
            "• *Produto:* \(productName)"
        ]
        if !customizationSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("• *Personalização:* \(customizationSummary)")
        }
        lines.append("• *Quantidade:* \(quantity) un.")
        lines.append("• *Valor unitário:* \(unitBRL)")
        if quantity > 1 {
            lines.append("• *Total do pedido:* \(totalBRL)")
        }
        lines.append("")
        lines.append("Produzido artesanalmente sob encomenda para você 🌸")
        return lines.joined(separator: "\n")
    }

    public static func whatsappCustomerInviteText(
        customerName: String,
        favoriteAroma: String,
        atelierName: String = "Lavoratto Fragrances"
    ) -> String {
        let firstName = customerName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: " ")
            .first
            .map(String.init) ?? customerName
        return """
        Oi, \(firstName)! Tudo bem? 🌸
        Aqui é da *\(atelierName)*. Lembrei de você porque sei que você gosta muito de *\(favoriteAroma)*!
        Acabei de preparar novidades e algumas peças especiais disponíveis na Lavoratto — quer que eu te mande as fotos e os valores? ✨
        """
    }

    public static func inventoryCSV(ingredients: [IngredientSnapshot]) -> String {
        var rows = ["Nome;Categoria;Unidade;Estoque Atual;Estoque Mínimo;Custo Médio Unitário;Valor na Prateleira;Usos"]
        for item in ingredients.sorted(by: { $0.name < $1.name }) {
            let line = [
                escapeCSV(item.name),
                escapeCSV(item.category.displayName),
                item.unit.shortLabel,
                decimalBR(item.stockQuantity),
                decimalBR(item.minimumStock),
                decimalBR(item.averageUnitCost, digits: 4),
                decimalBR(item.stockValue),
                "\(item.usageCount)"
            ].joined(separator: ";")
            rows.append(line)
        }
        return rows.joined(separator: "\n")
    }

    public static func monthlyFinanceCSV(
        summary: MonthlyFinancialSummary,
        orders: [OrderSnapshot],
        expenses: [ExpenseSnapshot]
    ) -> String {
        let monthFormatter = DateFormatter()
        monthFormatter.locale = Locale(identifier: "pt_BR")
        monthFormatter.dateFormat = "MMMM/yyyy"
        let monthTitle = monthFormatter.string(from: summary.month).capitalized

        var lines: [String] = [
            "Resumo Financeiro — \(monthTitle)",
            "Indicador;Valor (R$)",
            "Faturamento Bruto;\(decimalBR(summary.grossRevenue))",
            "Taxas de Pagamento;\(decimalBR(summary.paymentFees))",
            "Custo dos Itens Vendidos (CMV);\(decimalBR(summary.costOfGoodsSold))",
            "Despesas Fixas e Operacionais;\(decimalBR(summary.operatingExpenses))",
            "Lucro Real das Vendas;\(decimalBR(summary.salesNetProfit))",
            "Compras na Prateleira (Insumos);\(decimalBR(summary.inventoryPurchases))",
            "Compras de Novidades;\(decimalBR(summary.noveltyPurchases))",
            "Dinheiro Livre no Caixa;\(decimalBR(summary.freeCashFlow))",
            "",
            "Vendas Entregues",
            "Cliente;Produto;Tipo;Canal;Qtd;Total Líquido;Lucro"
        ]

        let calendar = Calendar.current
        for order in orders where order.status == .delivered && calendar.isDate(order.effectiveDate, equalTo: summary.month, toGranularity: .month) {
            lines.append([
                escapeCSV(order.customerName),
                escapeCSV(order.productName),
                escapeCSV(order.kind.displayName),
                escapeCSV(order.channel.displayName),
                "\(order.quantity)",
                decimalBR(order.netRevenueAfterFees),
                decimalBR(order.netProfit)
            ].joined(separator: ";"))
        }

        lines.append("")
        lines.append("Despesas")
        lines.append("Descrição;Categoria;Valor")
        for expense in expenses where calendar.isDate(expense.date, equalTo: summary.month, toGranularity: .month) {
            lines.append([
                escapeCSV(expense.title),
                escapeCSV(expense.category.displayName),
                decimalBR(expense.amount)
            ].joined(separator: ";"))
        }

        return lines.joined(separator: "\n")
    }

    private static func escapeCSV(_ text: String) -> String {
        let clean = text.replacingOccurrences(of: ";", with: ",").replacingOccurrences(of: "\n", with: " ")
        return "\"\(clean)\""
    }

    private static func decimalBR(_ value: Double, digits: Int = 2) -> String {
        String(format: "%.\(digits)f", value).replacingOccurrences(of: ".", with: ",")
    }

    private static func formatBRL(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.numberStyle = .currency
        formatter.currencyCode = "BRL"
        return formatter.string(from: NSNumber(value: value)) ?? "R$ \(decimalBR(value))"
    }
}
