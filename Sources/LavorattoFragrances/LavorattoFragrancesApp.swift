import AppKit
import LavorattoCore
import SwiftData
import SwiftUI
import UserNotifications

final class AtelierAppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        if let outputDir = ProcessInfo.processInfo.environment["LAVORATTO_EXPORT_SCREENSHOTS"],
           !outputDir.isEmpty {
            NSApp.setActivationPolicy(.regular)
            Task { @MainActor in
                await ScreenshotExporter.run(outputDirectory: outputDir)
                NSApp.terminate(nil)
            }
            return
        }

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        if WeeklyReminderScheduler.supportsSystemNotifications {
            UNUserNotificationCenter.current().delegate = self
            WeeklyReminderScheduler.syncSchedule()
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        Task { @MainActor in
            NSApp.activate(ignoringOtherApps: true)
            NotificationCenter.default.post(name: .openWeeklyRitual, object: nil)
        }
        completionHandler()
    }
}

@main
struct LavorattoFragrancesApp: App {
    @NSApplicationDelegateAdaptor(AtelierAppDelegate.self) private var appDelegate
    @State private var appearanceStore = AtelierAppearanceStore()
    let container: ModelContainer

    init() {
        let isScreenshotMode = !(ProcessInfo.processInfo.environment["LAVORATTO_EXPORT_SCREENSHOTS"] ?? "").isEmpty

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

        let config: ModelConfiguration
        if isScreenshotMode {
            config = ModelConfiguration(isStoredInMemoryOnly: true)
        } else {
            let appSupportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            let storeFolder = appSupportURL.appendingPathComponent("LavorattoFragrances", isDirectory: true)
            try? FileManager.default.createDirectory(at: storeFolder, withIntermediateDirectories: true)
            let storeURL = storeFolder.appendingPathComponent("lavoratto.store")

            let legacyFolder = appSupportURL.appendingPathComponent("LavorattoAtelie", isDirectory: true)
            let legacyStoreURL = legacyFolder.appendingPathComponent("lavoratto.store")
            if !FileManager.default.fileExists(atPath: storeURL.path),
               FileManager.default.fileExists(atPath: legacyStoreURL.path) {
                for suffix in ["", "-wal", "-shm"] {
                    let src = URL(fileURLWithPath: legacyStoreURL.path + suffix)
                    let dst = URL(fileURLWithPath: storeURL.path + suffix)
                    if FileManager.default.fileExists(atPath: src.path) {
                        try? FileManager.default.copyItem(at: src, to: dst)
                    }
                }
            }
            config = ModelConfiguration(url: storeURL)
        }

        do {
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Não foi possível abrir o banco de dados da Lavoratto Fragrances: \(error)")
        }

        SampleDataSeeder.seedIfNeeded(context: container.mainContext)
    }

    var body: some Scene {
        WindowGroup("Lavoratto Fragrances") {
            RootNavigationView()
                .environment(appearanceStore)
                .frame(minWidth: 1080, minHeight: 700)
                .preferredColorScheme(appearanceStore.preferredColorScheme)
                .tint(AtelierTheme.accent)
                .onAppear {
                    appearanceStore.applyToApplication()
                }
        }
        .modelContainer(container)
        .windowStyle(.titleBar)
        .defaultSize(width: 1260, height: 800)
        .commands {
            SidebarCommands()
        }

        Settings {
            AtelierSettingsWindowView()
                .modelContainer(container)
                .environment(appearanceStore)
                .preferredColorScheme(appearanceStore.preferredColorScheme)
                .tint(AtelierTheme.accent)
        }
    }
}
