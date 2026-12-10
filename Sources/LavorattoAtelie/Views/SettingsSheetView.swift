import LavorattoCore
import SwiftData
import SwiftUI

extension Notification.Name {
    static let didStartFromZero = Notification.Name("lavoratto.didStartFromZero")
}

struct AtelierSettingsWindowView: View {
    @Environment(\.modelContext) private var context
    @Query private var settingsList: [AtelierSettings]

    var body: some View {
        ZStack {
            AtelierCanvasBackground()

            if let settings = settingsList.first {
                AtelierSettingsWindowContent(settings: settings)
            } else {
                ProgressView()
                    .tint(AtelierTheme.accent)
            }
        }
        .frame(width: 560, height: 560)
        .onAppear {
            if settingsList.isEmpty {
                context.insert(AtelierSettings())
                try? context.save()
            }
        }
    }
}

private struct AtelierSettingsWindowContent: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AtelierAppearanceStore.self) private var appearanceStore

    @Bindable var settings: AtelierSettings

    @State private var showResetConfirm = false
    @State private var showClearAllConfirm = false
    @State private var reminderEnabled: Bool = WeeklyReminderScheduler.isEnabled
    @State private var reminderWeekday: Int = WeeklyReminderScheduler.weekday
    @State private var reminderHour: Int = WeeklyReminderScheduler.hour

    private let weekdayOptions = [6, 7, 1, 2, 3, 4, 5]
    private let hourOptions = Array(8...21)

    var body: some View {
        @Bindable var bindableAppearance = appearanceStore

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("CONFIGURAÇÕES")
                        .microEyebrow()
                    Text("Preferências do Ateliê")
                        .font(AtelierTheme.editorialTitle(24))
                        .foregroundStyle(AtelierTheme.inkPrimary)
                    Text("Aparência, padrões das fórmulas, verba criativa e lembretes.")
                        .font(AtelierTheme.bodyFont(13))
                        .foregroundStyle(AtelierTheme.inkSecondary)
                }

                // Aparência (Claro / Escuro / Sistema)
                VStack(alignment: .leading, spacing: 10) {
                    Text("APARÊNCIA DO ATELIÊ")
                        .microEyebrow()

                    AtelierSegmentedControl(
                        options: AtelierAppearancePreference.allCases,
                        selection: $bindableAppearance.preference,
                        title: { $0.displayName }
                    )
                }
                .quietCard(padding: 18)

                // Identidade & Precificação
                VStack(alignment: .leading, spacing: 12) {
                    Text("IDENTIDADE & PRECIFICAÇÃO PADRÃO")
                        .microEyebrow()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Nome do ateliê")
                            .font(AtelierTheme.bodyFont(12))
                            .foregroundStyle(AtelierTheme.inkSecondary)
                        TextField("Lavoratto Ateliê", text: $settings.atelierName)
                            .atelierField()
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Perda (%)")
                                .font(AtelierTheme.bodyFont(12))
                                .foregroundStyle(AtelierTheme.inkSecondary)
                            TextField("4", value: $settings.defaultWastePercentage, format: .number)
                                .atelierField()
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Taxa cartão (%)")
                                .font(AtelierTheme.bodyFont(12))
                                .foregroundStyle(AtelierTheme.inkSecondary)
                            TextField("4", value: $settings.defaultPaymentFeePercentage, format: .number)
                                .atelierField()
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Margem alvo (%)")
                                .font(AtelierTheme.bodyFont(12))
                                .foregroundStyle(AtelierTheme.inkSecondary)
                            TextField("55", value: $settings.defaultTargetMarginPercentage, format: .number)
                                .atelierField()
                        }
                    }
                }
                .quietCard(padding: 18)

                // Verba Criativa
                VStack(alignment: .leading, spacing: 12) {
                    Text("VERBA CRIATIVA PARA NOVIDADES")
                        .microEyebrow()

                    AtelierDropdown(
                        items: CreativeBudgetMode.allCases,
                        selection: Binding(
                            get: { settings.creativeBudgetMode },
                            set: { settings.creativeBudgetMode = $0 }
                        ),
                        title: { $0.displayName }
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(settings.creativeBudgetMode == .percentageOfProfit ? "Percentual do lucro (%)" : "Limite mensal fixo (R$)")
                            .font(AtelierTheme.bodyFont(12))
                            .foregroundStyle(AtelierTheme.inkSecondary)
                        TextField("15", value: $settings.creativeBudgetValue, format: .number)
                            .atelierField()
                    }
                }
                .quietCard(padding: 18)

                // Prateleira
                VStack(alignment: .leading, spacing: 10) {
                    Text("PRATELEIRA")
                        .microEyebrow()

                    AtelierStepperRow(
                        title: "Aviso de item parado",
                        value: $settings.stagnantWarningDays,
                        range: 10...120,
                        step: 5,
                        valueFormatter: { "\($0) dias" }
                    )

                    Divider().overlay(AtelierTheme.hairline)

                    AtelierStepperRow(
                        title: "Usos para virar Campeão",
                        value: $settings.championUsageThreshold,
                        range: 2...30,
                        step: 1,
                        valueFormatter: { "\($0) usos" }
                    )
                }
                .quietCard(padding: 18)

                // Ritual Semanal
                VStack(alignment: .leading, spacing: 12) {
                    Text("RITUAL SEMANAL (2 MIN)")
                        .microEyebrow()

                    AtelierToggleRow(
                        title: "Lembrete gentil no Mac",
                        subtitle: "Notificação semanal para fechar a semana",
                        isOn: $reminderEnabled
                    )
                    .onChange(of: reminderEnabled) { _, val in
                        WeeklyReminderScheduler.isEnabled = val
                    }

                    if reminderEnabled {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Dia")
                                    .font(AtelierTheme.bodyFont(12))
                                    .foregroundStyle(AtelierTheme.inkSecondary)
                                AtelierDropdown(
                                    items: weekdayOptions,
                                    selection: $reminderWeekday,
                                    title: { WeeklyReminderScheduler.weekdayDisplayName($0) }
                                )
                                .onChange(of: reminderWeekday) { _, val in
                                    WeeklyReminderScheduler.weekday = val
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Horário")
                                    .font(AtelierTheme.bodyFont(12))
                                    .foregroundStyle(AtelierTheme.inkSecondary)
                                AtelierDropdown(
                                    items: hourOptions,
                                    selection: $reminderHour,
                                    title: { String(format: "%02dh00", $0) }
                                )
                                .onChange(of: reminderHour) { _, val in
                                    WeeklyReminderScheduler.hour = val
                                }
                            }
                        }
                    }
                }
                .quietCard(padding: 18)

                // Dados do Ateliê
                VStack(alignment: .leading, spacing: 12) {
                    Text("DADOS DO ATELIÊ")
                        .microEyebrow()

                    HStack(spacing: 12) {
                        Button("Restaurar exemplos") {
                            showResetConfirm = true
                        }
                        .buttonStyle(AtelierQuietButtonStyle())

                        Spacer()

                        Button("Começar do zero") {
                            showClearAllConfirm = true
                        }
                        .buttonStyle(AtelierQuietButtonStyle())
                        .foregroundStyle(AtelierTheme.gentleWarm)
                    }
                }
                .quietCard(padding: 18)
            }
            .padding(26)
        }
        .onDisappear {
            try? context.save()
        }
        .alert("Restaurar exemplos da Lavoratto?", isPresented: $showResetConfirm) {
            Button("Cancelar", role: .cancel) {}
            Button("Restaurar", role: .destructive) {
                SampleDataSeeder.resetData(context: context, includeSamples: true)
                try? context.save()
                dismiss()
            }
        } message: {
            Text("Isso substituirá os dados atuais pelo catálogo de demonstração da Lavoratto.")
        }
        .alert("Começar com tudo em branco?", isPresented: $showClearAllConfirm) {
            Button("Cancelar", role: .cancel) {}
            Button("Limpar tudo", role: .destructive) {
                SampleDataSeeder.resetData(context: context, includeSamples: false)
                try? context.save()
                dismiss()
                NotificationCenter.default.post(name: .didStartFromZero, object: nil)
            }
        } message: {
            Text("Todos os insumos, produtos, vendas e coleções serão apagados.")
        }
    }
}
