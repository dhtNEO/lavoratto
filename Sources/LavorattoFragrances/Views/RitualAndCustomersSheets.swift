import AppKit
import LavorattoCore
import SwiftData
import SwiftUI

// MARK: - 1. Caderninho Leve de Clientes

struct CustomerNotebookSheet: View {
    @Environment(\.dismiss) private var dismiss

    let orders: [OrderRecord]
    let settings: SettingsSnapshot
    let onRepeatCustomerOrder: (OrderRecord) -> Void

    @State private var searchText: String = ""
    @State private var copiedCustomerName: String?

    private var profiles: [CustomerProfile] {
        let all = CustomerNotebook.buildProfiles(from: orders.map { $0.snapshot() })
        guard !searchText.isEmpty else { return all }
        return all.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
                || $0.favoriteAroma.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        GuidedStepContainer(
            eyebrow: "CADERNINHO DE CLIENTES",
            title: "Suas clientes e aromas favoritos",
            subtitle: "Montado sozinho pelas suas vendas — útil para oferecer novidades ou repetir um pedido.",
            progress: 1.0,
            onClose: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Buscar cliente ou aroma...", text: $searchText)
                    .textFieldStyle(.roundedBorder)

                if let copiedCustomerName {
                    GentleNoteLine(
                        glyph: .sparkle,
                        message: "Convite personalizado para \(copiedCustomerName) copiado! Só colar (⌘V) no WhatsApp.",
                        tint: AtelierTheme.positive,
                        background: AtelierTheme.positiveTint
                    )
                }

                if profiles.isEmpty {
                    QuietEmptyState(
                        glyph: .bag,
                        title: "Nenhuma cliente anotada ainda",
                        message: "Quando você registrar vendas com o nome da cliente, eu guardo o aroma favorito dela aqui."
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(profiles) { profile in
                                HStack(spacing: 14) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(profile.displayName)
                                            .font(AtelierTheme.editorialSubtitle(16))
                                            .foregroundStyle(AtelierTheme.inkPrimary)

                                        Text("\(profile.favoriteSummaryLine) · \(profile.ordersCount) pedido(s) · \(AtelierFormat.brl(profile.totalSpent))")
                                            .font(.caption)
                                            .foregroundStyle(AtelierTheme.accent)

                                        Text("Último: \(profile.lastProductName) (\(AtelierFormat.shortDate(profile.lastOrderDate)))")
                                            .font(.caption2)
                                            .foregroundStyle(AtelierTheme.inkSecondary)
                                    }

                                    Spacer()

                                    Button("Convite") {
                                        copyInvite(for: profile)
                                    }
                                    .buttonStyle(AtelierQuietButtonStyle())

                                    if let lastOrder = orders.first(where: { $0.id == profile.lastOrderId }) {
                                        Button("Vender igual") {
                                            dismiss()
                                            onRepeatCustomerOrder(lastOrder)
                                        }
                                        .buttonStyle(AtelierPrimaryButtonStyle())
                                    }
                                }
                                .padding(.vertical, 12)
                                .padding(.horizontal, 14)

                                if profile.id != profiles.last?.id {
                                    Divider().overlay(AtelierTheme.hairline)
                                }
                            }
                        }
                        .quietCard(padding: 4)
                    }
                    .frame(maxHeight: 320)
                }
            }
        } footer: {
            HStack {
                Spacer()
                Button("Fechar") { dismiss() }
                    .buttonStyle(AtelierPrimaryButtonStyle())
            }
        }
        .frame(width: 600)
    }

    private func copyInvite(for profile: CustomerProfile) {
        let text = ExportService.whatsappCustomerInviteText(
            customerName: profile.displayName,
            favoriteAroma: profile.favoriteAroma,
            atelierName: settings.atelierName
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copiedCustomerName = profile.displayName
    }
}

// MARK: - 2. Ritual de 2 Minutos da Sexta-feira (State Machine)

struct WeeklyRitualSheet: View {
    @Environment(\.dismiss) private var dismiss

    let orders: [OrderRecord]
    let purchases: [PurchaseRecord]
    let expenses: [ExpenseRecord]
    let formulas: [ProductFormula]
    let ingredients: [Ingredient]
    let readyStock: [ReadyStockItem]
    let collections: [ProductCollection]
    let settings: SettingsSnapshot

    @State private var machine = WeeklyRitualMachine()
    @State private var showSaleSheet = false
    @State private var showPurchaseSheet = false
    @State private var showExpenseSheet = false

    private var summary: WeeklySummary {
        WeeklyRitualMachine.summarizeWeek(
            orders: orders.map { $0.snapshot() },
            purchases: purchases.map { $0.snapshot() },
            expenses: expenses.map { $0.snapshot() }
        )
    }

    var body: some View {
        let progress = Double(machine.currentStepNumber) / Double(max(1, machine.totalSteps))

        GuidedStepContainer(
            eyebrow: "RITUAL DA SEMANA · PASSO \(machine.currentStepNumber) DE \(machine.totalSteps)",
            title: machine.step.title,
            subtitle: machine.step.subtitle,
            progress: progress,
            onClose: { dismiss() }
        ) {
            Group {
                switch machine.step {
                case .checkSales:
                    checkSalesStep
                case .checkPurchasesAndExpenses:
                    checkPurchasesStep
                case .summary:
                    summaryStep
                }
            }
        } footer: {
            HStack {
                if machine.step != .checkSales {
                    Button("Voltar") { machine.back() }
                        .buttonStyle(AtelierQuietButtonStyle())
                }
                Spacer()
                if machine.step == .summary {
                    Button("Concluir fechamento") {
                        WeeklyReminderScheduler.markCompleted()
                        dismiss()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle(tint: AtelierTheme.positive))
                } else {
                    Button(machine.step == .checkSales ? "Tudo certo, continuar" : "Ver resumo da semana") {
                        machine.next()
                    }
                    .buttonStyle(AtelierPrimaryButtonStyle())
                }
            }
        }
        .frame(width: 550)
        .sheet(isPresented: $showSaleSheet) {
            SaleWizardSheet(
                formulas: formulas,
                ingredients: ingredients,
                readyStock: readyStock,
                collections: collections,
                settings: settings
            )
        }
        .sheet(isPresented: $showPurchaseSheet) {
            PurchaseWizardSheet(
                ingredients: ingredients,
                collections: collections,
                purchases: purchases,
                orders: orders,
                expenses: expenses,
                settings: settings
            )
        }
        .sheet(isPresented: $showExpenseSheet) {
            QuickExpenseSheet(defaultDate: Date())
        }
    }

    private var checkSalesStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 24) {
                QuietNumberBlock(
                    eyebrow: "VENDAS NOS ÚLTIMOS 7 DIAS",
                    value: "\(summary.ordersCount)",
                    detail: "\(summary.unitsSold) peça(s)"
                )
                QuietNumberBlock(
                    eyebrow: "TOTAL ENTREGUE",
                    value: AtelierFormat.brl(summary.grossRevenue),
                    detail: "\(summary.deliveredOrdersCount) entregue(s)"
                )
            }
            .quietCard(padding: 18)

            Button {
                showSaleSheet = true
            } label: {
                Label("Anotar venda que faltou", systemImage: "plus")
            }
            .buttonStyle(AtelierQuietButtonStyle())
        }
    }

    private var checkPurchasesStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 24) {
                QuietNumberBlock(
                    eyebrow: "COMPRAS NA PRATELEIRA",
                    value: AtelierFormat.brl(summary.purchasesTotal),
                    detail: "\(summary.purchasesCount) compra(s) na semana"
                )
                QuietNumberBlock(
                    eyebrow: "DESPESAS ANOTADAS",
                    value: AtelierFormat.brl(summary.expensesTotal),
                    detail: "\(summary.expensesCount) despesa(s) na semana"
                )
            }
            .quietCard(padding: 18)

            HStack(spacing: 10) {
                Button {
                    showPurchaseSheet = true
                } label: {
                    Label("Anotar compra", systemImage: "plus")
                }
                .buttonStyle(AtelierQuietButtonStyle())

                Button {
                    showExpenseSheet = true
                } label: {
                    Label("Anotar despesa", systemImage: "plus")
                }
                .buttonStyle(AtelierQuietButtonStyle())
            }
        }
    }

    private var summaryStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 24) {
                QuietNumberBlock(eyebrow: "ENTROU", value: AtelierFormat.brl(summary.grossRevenue))
                QuietNumberBlock(
                    eyebrow: "LUCRO REAL",
                    value: AtelierFormat.brl(summary.netProfit),
                    valueColor: summary.netProfit >= 0 ? AtelierTheme.positive : AtelierTheme.gentleWarm
                )
                QuietNumberBlock(eyebrow: "PEÇAS VENDIDAS", value: "\(summary.unitsSold)")
            }
            .quietCard(padding: 18)

            if !summary.topProductsSold.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("O QUE SAIU DA PRATELEIRA")
                        .microEyebrow()
                    Text(summary.topProductsSold.joined(separator: "  ·  "))
                        .font(.subheadline)
                        .foregroundStyle(AtelierTheme.inkPrimary)
                }
                .quietCard(padding: 14, background: AtelierTheme.surfaceSubtle)
            }

            GentleNoteLine(
                glyph: .sparkle,
                message: "Semana conferida! Bom descanso e ótimas criações.",
                tint: AtelierTheme.positive,
                background: AtelierTheme.positiveTint
            )
        }
    }
}
