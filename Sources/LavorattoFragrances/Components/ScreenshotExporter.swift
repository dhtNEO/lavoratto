import AppKit
import LavorattoCore
import SwiftData
import SwiftUI

@MainActor
enum ScreenshotExporter {
    static func run(outputDirectory: String) async {
        let outputURL = URL(fileURLWithPath: outputDirectory, isDirectory: true)
        try? FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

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

        guard let container = try? ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        ) else {
            fputs("ScreenshotExporter: failed to create in-memory ModelContainer\n", stderr)
            return
        }

        SampleDataSeeder.seedIfNeeded(context: container.mainContext)

        // Hide default WindowGroup window so only our crisp capture window renders.
        for win in NSApp.windows {
            win.orderOut(nil)
        }

        let mainShots: [(filename: String, section: AtelierSection, pref: AtelierAppearancePreference)] = [
            ("01-hoje-claro.png", .today, .light),
            ("02-hoje-escuro.png", .today, .dark),
            ("03-produtos.png", .products, .light),
            ("04-prateleira.png", .shelf, .light),
            ("05-dinheiro.png", .money, .light)
        ]

        let mainWindow = makeCaptureWindow(size: NSSize(width: 1280, height: 800), title: "Lavoratto Fragrances")
        let appearanceStore = AtelierAppearanceStore()

        for shot in mainShots {
            appearanceStore.preference = shot.pref
            appearanceStore.applyToApplication()
            mainWindow.appearance = appearanceStore.nsAppearance

            let rootView = ScreenshotShellView(section: shot.section)
                .modelContainer(container)
                .environment(appearanceStore)
                .preferredColorScheme(appearanceStore.preferredColorScheme)
                .tint(AtelierTheme.accent)
                .frame(width: 1280, height: 800)

            let hosting = NSHostingView(rootView: rootView)
            hosting.frame = NSRect(origin: .zero, size: NSSize(width: 1280, height: 800))
            mainWindow.contentView = hosting
            mainWindow.makeKeyAndOrderFront(nil)

            try? await Task.sleep(for: .milliseconds(700))
            hosting.layoutSubtreeIfNeeded()
            mainWindow.displayIfNeeded()

            savePNG(from: hosting, to: outputURL.appendingPathComponent(shot.filename))
        }

        mainWindow.orderOut(nil)

        // Capture native Settings window (⌘,)
        appearanceStore.preference = .light
        appearanceStore.applyToApplication()
        let settingsWindow = makeCaptureWindow(size: NSSize(width: 560, height: 560), title: "Preferências — Lavoratto Fragrances")
        settingsWindow.appearance = appearanceStore.nsAppearance

        let settingsView = AtelierSettingsWindowView()
            .modelContainer(container)
            .environment(appearanceStore)
            .preferredColorScheme(appearanceStore.preferredColorScheme)
            .tint(AtelierTheme.accent)

        let settingsHosting = NSHostingView(rootView: settingsView)
        settingsHosting.frame = NSRect(origin: .zero, size: NSSize(width: 560, height: 560))
        settingsWindow.contentView = settingsHosting
        settingsWindow.makeKeyAndOrderFront(nil)

        try? await Task.sleep(for: .milliseconds(650))
        settingsHosting.layoutSubtreeIfNeeded()
        settingsWindow.displayIfNeeded()

        savePNG(from: settingsHosting, to: outputURL.appendingPathComponent("06-preferencias.png"))
        settingsWindow.orderOut(nil)
    }

    private static func makeCaptureWindow(size: NSSize, title: String) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: CGPoint(x: 80, y: 80), size: size),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    private static func savePNG(from view: NSView, to fileURL: URL) {
        let bounds = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else {
            fputs("ScreenshotExporter: failed bitmapImageRepForCachingDisplay for \(fileURL.lastPathComponent)\n", stderr)
            return
        }
        view.cacheDisplay(in: bounds, to: rep)
        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            fputs("ScreenshotExporter: failed PNG encoding for \(fileURL.lastPathComponent)\n", stderr)
            return
        }
        try? pngData.write(to: fileURL)
    }
}

private struct ScreenshotShellView: View {
    let section: AtelierSection

    @Environment(AtelierAppearanceStore.self) private var appearanceStore
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \Ingredient.name) private var ingredients: [Ingredient]
    @Query(sort: \ProductFormula.name) private var formulas: [ProductFormula]
    @Query(sort: \ProductCollection.createdAt, order: .reverse) private var collections: [ProductCollection]
    @Query(sort: \ReadyStockItem.producedAt, order: .reverse) private var readyStock: [ReadyStockItem]
    @Query(sort: \OrderRecord.orderedAt, order: .reverse) private var orders: [OrderRecord]
    @Query(sort: \PurchaseRecord.purchasedAt, order: .reverse) private var purchases: [PurchaseRecord]
    @Query(sort: \ExpenseRecord.date, order: .reverse) private var expenses: [ExpenseRecord]
    @Query(sort: \SampleUsageRecord.date, order: .reverse) private var sampleUsages: [SampleUsageRecord]
    @Query private var settingsList: [AtelierSettings]

    private var settingsSnapshot: SettingsSnapshot {
        settingsList.first?.snapshot() ?? SettingsSnapshot()
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                LavorattoCrest(atelierName: settingsSnapshot.atelierName)

                VStack(spacing: 6) {
                    ForEach(AtelierSection.allCases) { item in
                        let isSelected = item == section
                        HStack(spacing: 12) {
                            AtelierIcon(
                                item.glyph,
                                size: 18,
                                lineWidth: isSelected ? 1.55 : 1.25,
                                color: isSelected ? AtelierTheme.accent : AtelierTheme.inkSecondary,
                                fillColor: isSelected ? AtelierTheme.accent : AtelierTheme.champagne
                            )
                            Text(item.title)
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
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)

                Spacer()

                VStack(spacing: 0) {
                    Divider().overlay(AtelierTheme.hairline)
                    HStack(spacing: 6) {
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

                        Image(systemName: colorScheme == .dark ? "sun.max" : "moon.stars")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AtelierTheme.champagne)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(AtelierTheme.surfaceSolid))
                            .overlay(Circle().strokeBorder(AtelierTheme.hairline, lineWidth: 0.75))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                }
            }
            .frame(width: 225)
            .background(AtelierTheme.sidebar)

            Rectangle()
                .fill(AtelierTheme.hairline)
                .frame(width: 0.75)

            ZStack {
                AtelierCanvasBackground()
                detailContent
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch section {
        case .today:
            TodayHomeView(
                ingredients: ingredients,
                formulas: formulas,
                readyStock: readyStock,
                orders: orders,
                purchases: purchases,
                expenses: expenses,
                settings: settingsSnapshot,
                onStartSale: {},
                onStartPurchase: {},
                onStartFormula: {},
                onOpenCustomers: {},
                onOpenWeeklyRitual: {},
                onStartOnboarding: {},
                onRepeatOrder: { _ in },
                onNavigate: { _ in }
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
                onOpenCustomers: {},
                onRepeatOrder: { _ in }
            )
        }
    }
}
