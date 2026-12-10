import LavorattoCore
import SwiftUI

struct QuietNumberBlock: View {
    let eyebrow: String
    let value: String
    var detail: String? = nil
    var valueColor: Color = AtelierTheme.inkPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow)
                .microEyebrow()
            Text(value)
                .font(AtelierTheme.editorialDisplay(29))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let detail {
                Text(detail)
                    .font(AtelierTheme.bodyFont(12))
                    .foregroundStyle(AtelierTheme.inkSecondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct QuietUnderlineTabBar<Tab: Hashable & Identifiable>: View where Tab: RawRepresentable, Tab.RawValue == String {
    let tabs: [Tab]
    @Binding var selection: Tab

    var body: some View {
        HStack(spacing: 28) {
            ForEach(tabs) { tab in
                let isSelected = selection == tab
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 7) {
                        Text(tab.rawValue)
                            .font(AtelierTheme.bodyFont(14.5, weight: isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? AtelierTheme.inkPrimary : AtelierTheme.inkSecondary)

                        Rectangle()
                            .fill(isSelected ? AtelierTheme.accent : Color.clear)
                            .frame(height: 1.75)
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(AtelierTheme.hairline)
                .frame(height: 0.75)
        }
    }
}

struct GentleNoteLine: View {
    let glyph: AtelierGlyph
    let message: String
    var tint: Color = AtelierTheme.inkSecondary
    var background: Color = AtelierTheme.surfaceSubtle

    var body: some View {
        HStack(spacing: 12) {
            AtelierIcon(glyph, size: 17, color: tint)
            Text(message)
                .font(AtelierTheme.bodyFont(13.5))
                .foregroundStyle(AtelierTheme.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AtelierTheme.hairline, lineWidth: 0.8)
        )
    }
}

struct QuietEmptyState: View {
    let glyph: AtelierGlyph
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            AtelierIcon(glyph, size: 30, lineWidth: 1.25, color: AtelierTheme.accent)
                .padding(16)
                .background(Circle().fill(AtelierTheme.accentTint))

            Text(title)
                .font(AtelierTheme.editorialTitle(20))
                .foregroundStyle(AtelierTheme.inkPrimary)

            Text(message)
                .font(AtelierTheme.bodyFont(13.5))
                .foregroundStyle(AtelierTheme.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(AtelierPrimaryButtonStyle())
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(40)
        .quietCard()
    }
}

struct GuidedStepContainer<Content: View, Footer: View>: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let progress: Double
    let onClose: () -> Void
    @ViewBuilder let content: () -> Content
    @ViewBuilder let footer: () -> Footer

    var body: some View {
        ZStack {
            AtelierCanvasBackground()

            VStack(alignment: .leading, spacing: 0) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(AtelierTheme.hairline)
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [AtelierTheme.accent, AtelierTheme.champagne],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * max(0, min(1, progress)))
                            .animation(.easeInOut(duration: 0.25), value: progress)
                    }
                }
                .frame(height: 2.5)

                VStack(alignment: .leading, spacing: 22) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(eyebrow)
                                .microEyebrow()
                            Text(title)
                                .font(AtelierTheme.editorialTitle(25))
                                .foregroundStyle(AtelierTheme.inkPrimary)
                            Text(subtitle)
                                .font(AtelierTheme.bodyFont(13.5))
                                .foregroundStyle(AtelierTheme.inkSecondary)
                        }
                        Spacer()
                        Button(action: onClose) {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AtelierTheme.inkSecondary)
                                .padding(9)
                                .background(Circle().fill(AtelierTheme.surface))
                                .overlay(Circle().strokeBorder(AtelierTheme.hairline, lineWidth: 0.7))
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    content()

                    BotanicalDivider()

                    footer()
                }
                .padding(30)
            }
        }
        .tint(AtelierTheme.accent)
    }
}

struct AtelierPrimaryButtonStyle: ButtonStyle {
    var tint: Color = AtelierTheme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AtelierTheme.bodyFont(13.5, weight: .medium))
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .foregroundStyle(Color.white)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint, tint.opacity(0.86)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .opacity(configuration.isPressed ? 0.85 : 1.0)
            )
            .shadow(color: tint.opacity(0.24), radius: 8, x: 0, y: 3)
            .contentShape(Capsule(style: .continuous))
    }
}

struct AtelierQuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AtelierTheme.bodyFont(13.5, weight: .medium))
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .foregroundStyle(AtelierTheme.inkPrimary)
            .background(
                Capsule(style: .continuous)
                    .fill(AtelierTheme.surface.opacity(configuration.isPressed ? 0.7 : 1.0))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(AtelierTheme.hairline, lineWidth: 0.9)
            )
            .contentShape(Capsule(style: .continuous))
    }
}
