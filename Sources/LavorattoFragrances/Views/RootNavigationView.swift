import LavorattoCore
import SwiftData
import SwiftUI

enum AtelierSection: String, CaseIterable, Identifiable {
    case today
    case products
    case shelf
    case money

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "Hoje"
        case .products: return "Produtos"
        case .shelf: return "Prateleira"
        case .money: return "Dinheiro"
        }
    }

    var glyph: AtelierGlyph {
        switch self {
        case .today: return .sparkle
        case .products: return .flacon
        case .shelf: return .shelf
        case .money: return .ledger
        }
    }
}

struct RootNavigationView: View {
    @Environment(AtelierAppearanceStore.self) private var appearanceStore
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openSettings) private var openSettings

    @Query(sort: \Ingredient.name) private var ingredients: [Ingredient]
    @Query(sort: \ProductFormula.name) private var formulas: [ProductFormula]
    @Query(sort: \ProductCollection.createdAt, order: .reverse) private var collections: [ProductCollection]
    @Query(sort: \ReadyStockItem.producedAt, order: .reverse) private var readyStock: [ReadyStockItem]
    @Query(sort: \OrderRecord.orderedAt, order: .reverse) private var orders: [OrderRecord]
    @Query(sort: \PurchaseRecord.purchasedAt, order: .reverse) private var purchases: [PurchaseRecord]
    @Query(sort: \ExpenseRecord.date, order: .reverse) private var expenses: [ExpenseRecord]
    @Query(sort: \SampleUsageRecord.date, order: .reverse) private var sampleUsages: [SampleUsageRecord]
    @Query private var settingsList: [AtelierSettings]

    @State private var selectedSection: AtelierSection? = .today
    @State private var showSaleWizard = false
    @State private var showPurchaseWizard = false
    @State private var showFormulaWizard = false
    @State private var showWeeklyRitual = false
    @State private var showCustomerNotebook = false
    @State private var showOnboardingSheet = false
    @State private var repeatOrderTarget: OrderRecord?

    private var settingsSnapshot: SettingsSnapshot {
        settingsList.first?.snapshot() ?? SettingsSnapshot()
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                sidebarHeader

                VStack(spacing: 6) {
                    ForEach(AtelierSection.allCases) { section in
                        let isSelected = (selectedSection ?? .today) == section
                        Button {
                            selectedSection = section
                        } label: {
                            HStack(spacing: 12) {
                                AtelierIcon(
                                    section.glyph,
                                    size: 18,
                                    lineWidth: isSelected ? 1.55 : 1.25,
                                    color: isSelected ? AtelierTheme.accent : AtelierTheme.inkSecondary,
                                    fillColor: isSelected ? AtelierTheme.accent : AtelierTheme.champagne
                                )
                                Text(section.title)
                                    .font(AtelierTheme.bodyFont(14, weight: isSelected ? .semibold : .regular))
                                    .foregroundStyle(isSelected ? AtelierTheme.inkPrimary : AtelierTheme.inkSecondary)
                                Spacer()
                                if isSelected {
                                    Circle()
                                        .fill(AtelierTheme.accent)
                                        .frame(width: 5, height: 5)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isSelected ? AtelierTheme.surfaceSolid : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(isSelected ? AtelierTheme.hairline : Color.clear, lineWidth: 0.75)
                            )
                            .shadow(color: isSelected ? AtelierTheme.warmShadow : .clear, radius: 8, x: 0, y: 3)
                            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)

                Spacer()

                sidebarFooter
            }
            .background(AtelierTheme.sidebar)
            .navigationSplitViewColumnWidth(min: 205, ideal: 225, max: 250)
        } detail: {
            ZStack {
                AtelierCanvasBackground()
                detailView
            }
        }
        .sheet(isPresented: $showSaleWizard) {
            SaleWizardSheet(
                formulas: formulas,
                ingredients: ingredients,
                readyStock: readyStock,
                collections: collections,
                settings: settingsSnapshot
            )
        }
        .sheet(isPresented: $showPurchaseWizard) {
            PurchaseWizardSheet(
                ingredients: ingredients,
                collections: collections,
                purchases: purchases,
                orders: orders,
                expenses: expenses,
                settings: settingsSnapshot
            )
        }
        .sheet(isPresented: $showFormulaWizard) {
            FormulaWizardSheet(
                ingredients: ingredients,
                settings: settingsSnapshot
            )
        }
        .sheet(isPresented: $showOnboardingSheet) {
            StartFromZeroOnboardingSheet(settings: settingsSnapshot) { _ in
                selectedSection = .products
            }
        }
        .sheet(isPresented: $showWeeklyRitual) {
            WeeklyRitualSheet(
                orders: orders,
                purchases: purchases,
                expenses: expenses,
                formulas: formulas,
                ingredients: ingredients,
                readyStock: readyStock,
                collections: collections,
                settings: settingsSnapshot
            )
        }
        .sheet(isPresented: $showCustomerNotebook) {
            CustomerNotebookSheet(
                orders: orders,
                settings: settingsSnapshot
            ) { orderToRepeat in
                repeatOrderTarget = orderToRepeat
            }
        }
        .sheet(item: $repeatOrderTarget) { orderToRepeat in
            SaleWizardSheet(
                formulas: formulas,
                ingredients: ingredients,
                readyStock: readyStock,
                collections: collections,
                settings: settingsSnapshot,
                repeatFromOrder: orderToRepeat
            )
        }
        .onReceive(NotificationCenter.default.publisher(for: .openWeeklyRitual)) { _ in
            showWeeklyRitual = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .didStartFromZero)) { _ in
            selectedSection = .today
            showOnboardingSheet = true
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedSection ?? .today {
        case .today:
            TodayHomeView(
                ingredients: ingredients,
                formulas: formulas,
                readyStock: readyStock,
                orders: orders,
                purchases: purchases,
                expenses: expenses,
                settings: settingsSnapshot,
                onStartSale: { showSaleWizard = true },
                onStartPurchase: { showPurchaseWizard = true },
                onStartFormula: { showFormulaWizard = true },
                onOpenCustomers: { showCustomerNotebook = true },
                onOpenWeeklyRitual: { showWeeklyRitual = true },
                onStartOnboarding: { showOnboardingSheet = true },
                onRepeatOrder: { repeatOrderTarget = $0 },
                onNavigate: { selectedSection = $0 }
            )
        case .products:
            ProductsView(
                formulas: formulas,
                ingredients: ingredients,
                collections: collections,
                readyStock: readyStock,
                orders: orders,
                purchases: purchases,
                settings: settingsSnapshot
            )
        case .shelf:
            ShelfView(
                ingredients: ingredients,
                formulas: formulas,
                readyStock: readyStock,
                collections: collections,
                purchases: purchases,
                orders: orders,
                expenses: expenses,
                settings: settingsSnapshot
            )
        case .money:
            MoneyView(
                orders: orders,
                purchases: purchases,
                expenses: expenses,
                sampleUsages: sampleUsages,
                ingredients: ingredients,
                readyStock: readyStock,
                formulas: formulas,
                collections: collections,
                settings: settingsSnapshot,
                onOpenCustomers: { showCustomerNotebook = true },
                onRepeatOrder: { repeatOrderTarget = $0 }
            )
        }
    }

    private var sidebarHeader: some View {
        LavorattoCrest(atelierName: settingsSnapshot.atelierName)
    }

    private var sidebarFooter: some View {
        VStack(spacing: 0) {
            Divider().overlay(AtelierTheme.hairline)
            HStack(spacing: 6) {
                Button {
                    openSettings()
                } label: {
                    HStack(spacing: 10) {
                        AtelierIcon(.sliders, size: 15, color: AtelierTheme.inkSecondary)
                        Text("Preferências")
                            .font(AtelierTheme.bodyFont(13))
                            .foregroundStyle(AtelierTheme.inkSecondary)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("Preferências (⌘,)")

                Button {
                    appearanceStore.toggleLightDark(currentScheme: colorScheme)
                } label: {
                    Image(systemName: colorScheme == .dark ? "sun.max" : "moon.stars")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AtelierTheme.champagne)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(AtelierTheme.surfaceSolid))
                        .overlay(Circle().strokeBorder(AtelierTheme.hairline, lineWidth: 0.75))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(colorScheme == .dark ? "Mudar para modo claro" : "Mudar para modo escuro")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }
}
