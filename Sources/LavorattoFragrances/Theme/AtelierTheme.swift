import AppKit
import Observation
import SwiftUI

enum AtelierAppearancePreference: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "Sistema"
        case .light: return "Claro"
        case .dark: return "Escuro"
        }
    }
}

@Observable
@MainActor
final class AtelierAppearanceStore {
    private static let storageKey = "lavoratto.appearance.preference"

    var preference: AtelierAppearancePreference {
        didSet {
            UserDefaults.standard.set(preference.rawValue, forKey: Self.storageKey)
            applyToApplication()
        }
    }

    init() {
        let raw = UserDefaults.standard.string(forKey: Self.storageKey) ?? AtelierAppearancePreference.system.rawValue
        self.preference = AtelierAppearancePreference(rawValue: raw) ?? .system
    }

    var preferredColorScheme: ColorScheme? {
        switch preference {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var nsAppearance: NSAppearance? {
        switch preference {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }

    func applyToApplication() {
        NSApp?.appearance = nsAppearance
    }

    func toggleLightDark(currentScheme: ColorScheme) {
        switch preference {
        case .light:
            preference = .dark
        case .dark:
            preference = .light
        case .system:
            preference = (currentScheme == .dark) ? .light : .dark
        }
    }
}

enum AtelierTheme {
    // Sunlit Cotton Linen & Peony Atelier Palette (Light) / Velvet Espresso & Rose (Dark)
    static let canvas = adaptiveColor(light: "#F9F4EC", dark: "#191517")
    static let sidebar = adaptiveColor(light: "#F3ECE2", dark: "#201A1C")
    static let surfaceSolid = adaptiveColor(light: "#FFFDF9", dark: "#282124")
    static let surfaceSubtle = adaptiveColor(light: "#F5EDE4", dark: "#30282B")
    static let hairline = adaptiveColor(light: "#E7DBD0", dark: "#3D3236")

    static let surface: Color = Color(
        nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return isDark
                ? NSColor(hex: "#272023").withAlphaComponent(0.88)
                : NSColor.white.withAlphaComponent(0.84)
        }
    )

    static let warmShadow: Color = Color(
        nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return isDark
                ? NSColor.black.withAlphaComponent(0.30)
                : NSColor(hex: "#6B4A4F").withAlphaComponent(0.08)
        }
    )

    // Signature Peony Rose + Champagne + Botanical Sage
    static let accent = adaptiveColor(light: "#B96A77", dark: "#DF95A2")
    static let accentDeep = adaptiveColor(light: "#A35865", dark: "#C97D8A")
    static let accentTint = adaptiveColor(light: "#F7E9EB", dark: "#3B262B")
    static let champagne = adaptiveColor(light: "#B28A54", dark: "#D6B480")
    static let champagneTint = adaptiveColor(light: "#F7EFE2", dark: "#382E20")
    static let positive = adaptiveColor(light: "#5D7C65", dark: "#8DB095")
    static let positiveTint = adaptiveColor(light: "#ECF3EE", dark: "#243228")
    static let gentleWarm = adaptiveColor(light: "#C47B5B", dark: "#E19F82")
    static let gentleWarmTint = adaptiveColor(light: "#FBF0EA", dark: "#3A2922")

    static let inkPrimary = adaptiveColor(light: "#2B2123", dark: "#F4EEE9")
    static let inkSecondary = adaptiveColor(light: "#7C6E70", dark: "#B4A6A8")
    static let inkMuted = adaptiveColor(light: "#A89B9D", dark: "#827578")

    static func adaptiveColor(light: String, dark: String) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                return NSColor(hex: isDark ? dark : light)
            }
        )
    }

    static func color(fromHex hex: String) -> Color {
        Color(nsColor: NSColor(hex: hex))
    }

    // Native macOS Luxury Perfumery Typography
    static func editorialDisplay(_ size: CGFloat = 30) -> Font {
        .custom("Didot", size: size)
    }

    static func editorialTitle(_ size: CGFloat = 24) -> Font {
        .custom("Baskerville", size: size)
    }

    static func editorialSubtitle(_ size: CGFloat = 17) -> Font {
        .custom("Baskerville", size: size)
    }

    static func signatureScript(_ size: CGFloat = 18) -> Font {
        .custom("Snell Roundhand", size: size)
    }

    static func bodyFont(_ size: CGFloat = 14, weight: Font.Weight = .regular) -> Font {
        .custom("Avenir Next", size: size).weight(weight)
    }

    static func microLabelFont() -> Font {
        .custom("Avenir Next", size: 10.5).weight(.semibold)
    }
}

extension NSColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (185, 106, 119)
        }
        self.init(
            srgbRed: CGFloat(r) / 255.0,
            green: CGFloat(g) / 255.0,
            blue: CGFloat(b) / 255.0,
            alpha: 1.0
        )
    }
}

struct QuietCardModifier: ViewModifier {
    var padding: CGFloat = 24
    var background: Color = AtelierTheme.surface
    var borderColor: Color = AtelierTheme.hairline
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.75)
            )
            .shadow(color: AtelierTheme.warmShadow, radius: 16, x: 0, y: 6)
    }
}

struct EditorialHoverCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 18
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isHovered ? 1.012 : 1.0)
            .shadow(
                color: AtelierTheme.warmShadow.opacity(isHovered ? 1.45 : 0.8),
                radius: isHovered ? 20 : 12,
                x: 0,
                y: isHovered ? 8 : 4
            )
            .animation(.easeOut(duration: 0.18), value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

extension View {
    func quietCard(
        padding: CGFloat = 24,
        background: Color = AtelierTheme.surface,
        borderColor: Color = AtelierTheme.hairline,
        cornerRadius: CGFloat = 18
    ) -> some View {
        modifier(
            QuietCardModifier(
                padding: padding,
                background: background,
                borderColor: borderColor,
                cornerRadius: cornerRadius
            )
        )
    }

    func editorialHoverCard(cornerRadius: CGFloat = 18) -> some View {
        modifier(EditorialHoverCardModifier(cornerRadius: cornerRadius))
    }

    func microEyebrow() -> some View {
        self
            .font(AtelierTheme.microLabelFont())
            .tracking(1.6)
            .textCase(.uppercase)
            .foregroundStyle(AtelierTheme.inkMuted)
    }
}
