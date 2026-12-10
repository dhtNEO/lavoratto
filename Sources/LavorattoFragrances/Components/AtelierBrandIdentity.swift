import SwiftUI

/// Atmospheric sunlit linen & botanical background for the entire atelier canvas.
struct AtelierCanvasBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AtelierTheme.canvas

                if let bgImage = AtelierResources.image(named: "atelier_bg") {
                    Image(nsImage: bgImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .opacity(colorScheme == .dark ? 0.10 : 0.52)
                }

                // Soft morning sunlight radial glow in upper-right corner
                RadialGradient(
                    colors: [
                        colorScheme == .dark
                            ? AtelierTheme.accent.opacity(0.09)
                            : Color(nsColor: NSColor(hex: "#FFF9EE")).opacity(0.75),
                        Color.clear
                    ],
                    center: .topTrailing,
                    startRadius: 20,
                    endRadius: max(geo.size.width, geo.size.height) * 0.72
                )

                // Whispered blush warmth in bottom-left
                RadialGradient(
                    colors: [
                        AtelierTheme.accentTint.opacity(colorScheme == .dark ? 0.16 : 0.45),
                        Color.clear
                    ],
                    center: .bottomLeading,
                    startRadius: 10,
                    endRadius: max(geo.size.width, geo.size.height) * 0.65
                )

                // Gentle parchment veil so foreground cards stay ultra crisp
                AtelierTheme.canvas.opacity(colorScheme == .dark ? 0.68 : 0.28)
            }
        }
        .ignoresSafeArea()
    }
}

/// Bespoke Parisian-inspired perfumery medallion & wordmark for the sidebar.
struct LavorattoCrest: View {
    let atelierName: String

    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            ZStack {
                // Outer champagne wreath oval
                OvalWreathShape()
                    .stroke(AtelierTheme.champagne.opacity(0.75), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))
                    .frame(width: 52, height: 62)

                // Inner porcelain medallion
                Ellipse()
                    .fill(AtelierTheme.surfaceSolid)
                    .frame(width: 44, height: 54)
                    .overlay(
                        Ellipse()
                            .strokeBorder(AtelierTheme.champagne.opacity(0.45), lineWidth: 0.7)
                    )
                    .shadow(color: AtelierTheme.warmShadow, radius: 8, x: 0, y: 3)

                Text("L")
                    .font(.custom("Didot", size: 24))
                    .foregroundStyle(AtelierTheme.inkPrimary)
            }

            VStack(spacing: 1) {
                if atelierName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "lavoratto fragrances" {
                    Text("LAVORATTO")
                        .font(.custom("Didot", size: 15))
                        .tracking(4.2)
                        .foregroundStyle(AtelierTheme.inkPrimary)
                        .lineLimit(1)

                    Text("Fragrances")
                        .font(AtelierTheme.signatureScript(18))
                        .foregroundStyle(AtelierTheme.accent)
                } else {
                    Text(atelierName.uppercased())
                        .font(.custom("Didot", size: 13))
                        .tracking(3.0)
                        .foregroundStyle(AtelierTheme.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Text("perfumaria autoral")
                        .font(AtelierTheme.signatureScript(16))
                        .foregroundStyle(AtelierTheme.accent)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14)
        .padding(.top, 22)
        .padding(.bottom, 16)
    }
}

private struct OvalWreathShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addEllipse(in: rect)
        let top = CGPoint(x: rect.midX, y: rect.minY)
        path.move(to: CGPoint(x: top.x - 4, y: top.y - 2))
        path.addQuadCurve(to: CGPoint(x: top.x, y: top.y + 3), control: CGPoint(x: top.x - 1, y: top.y + 2))
        path.addQuadCurve(to: CGPoint(x: top.x + 4, y: top.y - 2), control: CGPoint(x: top.x + 1, y: top.y + 2))
        return path
    }
}

/// Delicate champagne hairline with a centered editorial glint.
struct BotanicalDivider: View {
    var body: some View {
        HStack(spacing: 10) {
            Rectangle()
                .fill(AtelierTheme.hairline)
                .frame(height: 0.75)
            AtelierIcon(.sparkle, size: 11, lineWidth: 1.1, color: AtelierTheme.champagne)
            Rectangle()
                .fill(AtelierTheme.hairline)
                .frame(height: 0.75)
        }
        .padding(.vertical, 2)
    }
}
