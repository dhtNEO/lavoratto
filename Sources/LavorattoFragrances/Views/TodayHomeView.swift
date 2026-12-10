import LavorattoCore
import SwiftData
import SwiftUI

struct TodayHomeView: View {
    @Environment(\.modelContext) private var context

    let ingredients: [Ingredient]
    let formulas: [ProductFormula]
    let readyStock: [ReadyStockItem]
    let orders: [OrderRecord]
    let purchases: [PurchaseRecord]
    let expenses: [ExpenseRecord]
    let settings: SettingsSnapshot

    let onStartSale: () -> Void
    let onStartPurchase: () -> Void
    let onStartFormula: () -> Void
    let onOpenCustomers: () -> Void
    let onOpenWeeklyRitual: () -> Void
    let onStartOnboarding: () -> Void
    let onRepeatOrder: (OrderRecord) -> Void
    let onNavigate: (AtelierSection) -> Void

    @State private var editingOrder: OrderRecord?

    private var now: Date { Date() }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: now)
        if hour < 12 { return "Bom dia" }
        if hour < 18 { return "Boa tarde" }
        return "Boa noite"
    }

    private var monthSummary: MonthlyFinancialSummary {
        FinancialCalculator.monthlySummary(
            month: now,
            orders: orders.map { $0.snapshot() },
            purchases: purchases.map { $0.snapshot() },
            expenses: expenses.map { $0.snapshot() },
            settings: settings
        )
    }

    private var activeOrders: [OrderRecord] {
        orders.filter { $0.status == .inProduction || $0.status == .quote }
    }

    private var topCraftIdea: CraftIdea? {
        ShelfAdvisor.generateCraftIdeas(
            formulas: formulas.map { $0.snapshot() },
            ingredients: ingredients.map { $0.snapshot() },
            paymentFeePercentage: settings.defaultPaymentFeePercentage,
            now: now,
            warningDays: settings.stagnantWarningDays,
            criticalDays: settings.stagnantCriticalDays,
            championUsageThreshold: settings.championUsageThreshold
        ).first(where: { !$0.rescuedIngredientNames.isEmpty })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                // Pinterest Sunlit Hero Moodboard Card
                ZStack(alignment: .trailing) {
                    if let heroImg = AtelierResources.image(named: "atelier_hero") {
                        Image(nsImage: heroImg)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 420, height: 215)
                            .clipped()
                            .mask(
                                LinearGradient(
                                    stops: [
                                        .init(color: .clear, location: 0.0),
                                        .init(color: .black.opacity(0.6), location: 0.35),
                                        .init(color: .black, location: 0.72)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .opacity(0.90)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center) {
                            HStack(spacing: 8) {
                                Text("seu caderno de aromas")
                                    .font(AtelierTheme.signatureScript(18))
                                    .foregroundStyle(AtelierTheme.accent)
                                Text("·  \(AtelierFormat.monthYear(now))")
                                    .microEyebrow()
                            }
                            Spacer()
                            HStack(spacing: 8) {
                                Button("Clientes") {
                                    onOpenCustomers()
                                }
                                .buttonStyle(AtelierQuietButtonStyle())

                                let highlightRitual = WeeklyReminderScheduler.isReminderDay(now: now) && !WeeklyReminderScheduler.isCompletedThisWeek(now: now)
                                Button("Fechar semana (2 min)") {
                                    onOpenWeeklyRitual()
                                }
                                .buttonStyle(AtelierQuietButtonStyle())
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(highlightRitual ? AtelierTheme.accent : Color.clear, lineWidth: 1.1)
                                )
                            }
                        }

                        Text("\(greeting), \(settings.atelierName)")
                            .font(AtelierTheme.editorialDisplay(35))
                            .foregroundStyle(AtelierTheme.inkPrimary)

                        Text(monthSummarySentence)
                            .font(AtelierTheme.bodyFont(14.5))
                            .foregroundStyle(AtelierTheme.inkSecondary)
                            .lineSpacing(4)
                            .frame(maxWidth: 480, alignment: .leading)
                    }
                    .padding(28)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(AtelierTheme.surfaceSolid.opacity(0.92))
                )
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(AtelierTheme.hairline, lineWidth: 0.8)
                )
                .shadow(color: AtelierTheme.warmShadow, radius: 18, x: 0, y: 8)

                // Start-from-zero gentle invitation when atelier is completely empty
                if formulas.isEmpty && ingredients.isEmpty {
                    HStack(spacing: 18) {
                        AtelierIcon(.sparkle, size: 22, color: AtelierTheme.accent)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(AtelierTheme.accentTint))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("A Lavoratto Fragrances está pronta para começar do zero")
                                .font(AtelierTheme.editorialSubtitle(17))
                                .foregroundStyle(AtelierTheme.inkPrimary)
                            Text("Vamos cadastrar em 2 minutinhos o produto que você mais vende?")
                                .font(.subheadline)
                                .foregroundStyle(AtelierTheme.inkSecondary)
                        }
                        Spacer()
                        Button("Começar guia de 2 min") {
                            onStartOnboarding()
                        }
                        .buttonStyle(AtelierPrimaryButtonStyle())
                    }
                    .quietCard(padding: 20, background: AtelierTheme.surface)
                }

                // 3 Charming Pinterest Action Cards (3-column boutique grid)
                VStack(alignment: .leading, spacing: 14) {
                    Text("O QUE VOCÊ QUER FAZER AGORA?")
                        .microEyebrow()

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3), spacing: 16) {
                        pinterestActionCard(
                            glyph: .bag,
                            title: "Registrar uma Venda",
                            subtitle: "Encomenda, pronta-entrega ou desapego.",
                            accent: AtelierTheme.accent,
                            tint: AtelierTheme.accentTint,
                            action: onStartSale
                        )
                        pinterestActionCard(
                            glyph: .essenceDrop,
                            title: "Anotar uma Compra",
                            subtitle: "Essência, frasco, caixa ou rótulo.",
                            accent: AtelierTheme.champagne,
                            tint: AtelierTheme.champagneTint,
                            action: onStartPurchase
                        )
                        pinterestActionCard(
                            glyph: .flacon,
                            title: "Criar Produto",
                            subtitle: "Monte a receita e veja custo e preço.",
                            accent: AtelierTheme.positive,
                            tint: AtelierTheme.positiveTint,
                            action: onStartFormula
                        )
                    }
                }

                // Active Orders (shown only when needed)
                if !activeOrders.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("EM ANDAMENTO AGORA")
                                .microEyebrow()
                            Spacer()
                            Button("Ver tudo em Dinheiro →") {
                                onNavigate(.money)
                            }
                            .buttonStyle(.plain)
                            .font(.caption)
                            .foregroundStyle(AtelierTheme.accent)
                        }

                        VStack(spacing: 0) {
                            ForEach(activeOrders.prefix(4)) { order in
                                HStack(spacing: 14) {
                                    Button {
                                        editingOrder = order
                                    } label: {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("\(order.customerName) — \(order.quantity)x \(order.productName)")
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(AtelierTheme.inkPrimary)
                                            if !order.customizationSummary.isEmpty {
                                                Text(order.customizationSummary)
                                                    .font(.caption)
                                                    .foregroundStyle(AtelierTheme.inkSecondary)
                                            }
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    Text(AtelierFormat.brl(order.snapshot().grossAmount))
                                        .font(.subheadline)
                                        .foregroundStyle(AtelierTheme.inkSecondary)
                                    Button("Marcar entregue") {
                                        AtelierStoreActions.advanceOrderStatus(
                                            context: context,
                                            order: order,
                                            to: .delivered,
                                            allIngredients: ingredients,
                                            readyStockItems: readyStock
                                        )
                                    }
                                    .buttonStyle(AtelierQuietButtonStyle())
                                }
                                .padding(.vertical, 14)
                                .padding(.horizontal, 18)

                                if order.id != activeOrders.prefix(4).last?.id {
                                    Divider().overlay(AtelierTheme.hairline)
                                }
                            }
                        }
                        .quietCard(padding: 4)
                    }
                }

                // Gentle Idea from Stagnant Shelf (if any)
                if let idea = topCraftIdea {
                    HStack(spacing: 16) {
                        AtelierIcon(.botanicalLeaf, size: 22, color: AtelierTheme.positive)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Dá para criar sem gastar nada novo")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AtelierTheme.inkPrimary)
                            Text("Você tem \(idea.essenceName) parada na prateleira — dá para montar até \(idea.maxBuildableUnits) un. de \(idea.formulaName) (\(AtelierFormat.brl(idea.suggestedUnitPrice))/un.).")
                                .font(.caption)
                                .foregroundStyle(AtelierTheme.inkSecondary)
                        }
                        Spacer()
                        Button("Ver ideias →") {
                            onNavigate(.shelf)
                        }
                        .buttonStyle(.plain)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AtelierTheme.accent)
                    }
                    .quietCard(padding: 18, background: AtelierTheme.surfaceSubtle)
                }
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(.horizontal, 40)
            .padding(.vertical, 34)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Hoje")
        .sheet(item: $editingOrder) { order in
            EditOrderSheet(
                order: order,
                allIngredients: ingredients,
                readyStockItems: readyStock,
                allFormulas: formulas,
                onRepeatOrder: onRepeatOrder
            )
        }
    }

    private var monthSummarySentence: String {
        if monthSummary.deliveredOrdersCount == 0 {
            return "Quando você registrar sua primeira venda do mês, o resumo de lucro aparece aqui."
        }
        return "Neste mês já entraram \(AtelierFormat.brl(monthSummary.grossRevenue)) em \(monthSummary.deliveredOrdersCount) venda(s) — seu lucro real até aqui é de \(AtelierFormat.brl(monthSummary.salesNetProfit))."
    }

    private func pinterestActionCard(
        glyph: AtelierGlyph,
        title: String,
        subtitle: String,
        accent: Color,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    AtelierIcon(glyph, size: 22, lineWidth: 1.3, color: accent, fillColor: accent)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(tint))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AtelierTheme.inkMuted)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(AtelierTheme.editorialSubtitle(17))
                        .foregroundStyle(AtelierTheme.inkPrimary)
                    Text(subtitle)
                        .font(AtelierTheme.bodyFont(12.5))
                        .foregroundStyle(AtelierTheme.inkSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .quietCard(padding: 20, cornerRadius: 18)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .editorialHoverCard(cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }
}
