import SwiftUI

enum AtelierGlyph: String, CaseIterable, Sendable {
    case sparkle
    case flacon
    case homeSpray
    case shelf
    case ledger
    case essenceDrop
    case giftBox
    case botanicalLeaf
    case tag
    case bag
    case sliders
}

/// Layered duotone boutique vector icon (soft tinted fill + fine espresso/rose stroke).
struct AtelierIcon: View {
    let glyph: AtelierGlyph
    var size: CGFloat = 18
    var lineWidth: CGFloat = 1.3
    var color: Color = AtelierTheme.inkPrimary
    var fillColor: Color? = nil

    init(
        _ glyph: AtelierGlyph,
        size: CGFloat = 18,
        lineWidth: CGFloat = 1.3,
        color: Color = AtelierTheme.inkPrimary,
        fillColor: Color? = nil
    ) {
        self.glyph = glyph
        self.size = size
        self.lineWidth = lineWidth
        self.color = color
        self.fillColor = fillColor
    }

    var body: some View {
        ZStack {
            AtelierGlyphFillShape(glyph: glyph)
                .fill((fillColor ?? color).opacity(0.20))

            AtelierGlyphStrokeShape(glyph: glyph)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
    }
}

private struct AtelierGlyphFillShape: Shape {
    let glyph: AtelierGlyph

    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24.0
        let sy = rect.height / 24.0
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: rect.minX + x * sx, y: rect.minY + y * sy, width: w * sx, height: h * sy)
        }

        var path = Path()
        switch glyph {
        case .sparkle:
            path.move(to: p(12, 3))
            path.addQuadCurve(to: p(21, 12), control: p(13.2, 10.8))
            path.addQuadCurve(to: p(12, 21), control: p(13.2, 13.2))
            path.addQuadCurve(to: p(3, 12), control: p(10.8, 13.2))
            path.addQuadCurve(to: p(12, 3), control: p(10.8, 10.8))
        case .flacon:
            // Liquid level inside perfume flacon
            path.addRoundedRect(in: r(6, 13, 12, 7.5), cornerSize: CGSize(width: 2.2 * sx, height: 2.2 * sy))
            path.addRoundedRect(in: r(9.5, 3, 5, 3.2), cornerSize: CGSize(width: 1 * sx, height: 1 * sy))
        case .homeSpray:
            path.addRoundedRect(in: r(7.3, 12.5, 8.9, 8.2), cornerSize: CGSize(width: 2 * sx, height: 2 * sy))
        case .shelf:
            path.addRoundedRect(in: r(5.5, 13.5, 5.5, 6), cornerSize: CGSize(width: 1.2 * sx, height: 1.2 * sy))
            path.addRoundedRect(in: r(13, 14.5, 5.5, 5), cornerSize: CGSize(width: 1.2 * sx, height: 1.2 * sy))
        case .ledger:
            path.addRoundedRect(in: r(4.5, 4.5, 7.5, 15), cornerSize: CGSize(width: 1.2 * sx, height: 1.2 * sy))
        case .essenceDrop:
            path.move(to: p(12, 3.5))
            path.addCurve(to: p(18, 14.2), control1: p(15, 7.8), control2: p(18, 10.8))
            path.addArc(center: p(12, 14.2), radius: 6 * sx, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            path.addCurve(to: p(12, 3.5), control1: p(6, 10.8), control2: p(9, 7.8))
        case .giftBox:
            path.addRoundedRect(in: r(4.5, 9, 15, 3.6), cornerSize: CGSize(width: 1 * sx, height: 1 * sy))
            path.addRect(r(10.7, 9, 2.6, 11))
        case .botanicalLeaf:
            path.move(to: p(10.5, 13.5))
            path.addQuadCurve(to: p(6.5, 8), control: p(6.2, 12.2))
            path.addQuadCurve(to: p(10.5, 13.5), control: p(10.8, 9.5))
            path.move(to: p(13.8, 9.8))
            path.addQuadCurve(to: p(19.2, 12.2), control: p(16.5, 8.2))
            path.addQuadCurve(to: p(13.8, 9.8), control: p(16.8, 13.4))
        case .tag:
            path.move(to: p(4.8, 11.5))
            path.addLine(to: p(4.8, 5))
            path.addLine(to: p(11.5, 5))
            path.addLine(to: p(19, 13))
            path.addLine(to: p(13.2, 19))
            path.closeSubpath()
        case .bag:
            path.addRoundedRect(in: r(5.5, 8.5, 13, 11.5), cornerSize: CGSize(width: 1.8 * sx, height: 1.8 * sy))
        case .sliders:
            path.addEllipse(in: r(7.5, 5.2, 3.6, 3.6))
            path.addEllipse(in: r(13.5, 10.7, 3.6, 3.6))
            path.addEllipse(in: r(8.5, 16.2, 3.6, 3.6))
        }
        return path
    }
}

private struct AtelierGlyphStrokeShape: Shape {
    let glyph: AtelierGlyph

    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24.0
        let sy = rect.height / 24.0
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: rect.minX + x * sx, y: rect.minY + y * sy, width: w * sx, height: h * sy)
        }

        var path = Path()

        switch glyph {
        case .sparkle:
            path.move(to: p(12, 2.5))
            path.addQuadCurve(to: p(21.5, 12), control: p(13.2, 10.8))
            path.addQuadCurve(to: p(12, 21.5), control: p(13.2, 13.2))
            path.addQuadCurve(to: p(2.5, 12), control: p(10.8, 13.2))
            path.addQuadCurve(to: p(12, 2.5), control: p(10.8, 10.8))
            path.move(to: p(19, 4))
            path.addLine(to: p(19, 6.2))
            path.move(to: p(17.9, 5.1))
            path.addLine(to: p(20.1, 5.1))

        case .flacon:
            path.addRoundedRect(in: r(5.5, 8.5, 13, 12.5), cornerSize: CGSize(width: 3 * sx, height: 3 * sy))
            path.addRoundedRect(in: r(9.5, 3, 5, 3.2), cornerSize: CGSize(width: 1 * sx, height: 1 * sy))
            path.move(to: p(10.2, 6.2))
            path.addLine(to: p(10.2, 8.5))
            path.move(to: p(13.8, 6.2))
            path.addLine(to: p(13.8, 8.5))
            path.addRoundedRect(in: r(8.5, 11.8, 7, 5.4), cornerSize: CGSize(width: 0.9 * sx, height: 0.9 * sy))
            path.move(to: p(10.2, 14.5))
            path.addLine(to: p(13.8, 14.5))

        case .homeSpray:
            path.addRoundedRect(in: r(7, 8.5, 9.5, 12.5), cornerSize: CGSize(width: 2.5 * sx, height: 2.5 * sy))
            path.move(to: p(10, 8.5))
            path.addLine(to: p(10, 6))
            path.addLine(to: p(13.5, 6))
            path.addLine(to: p(13.5, 8.5))
            path.move(to: p(9.5, 4.2))
            path.addLine(to: p(15, 4.2))
            path.move(to: p(17.5, 3.2))
            path.addLine(to: p(19.5, 2.5))
            path.move(to: p(18, 5.3))
            path.addLine(to: p(20.2, 5.3))
            path.move(to: p(9.2, 12.5))
            path.addLine(to: p(14.3, 12.5))

        case .shelf:
            path.move(to: p(3, 19.5))
            path.addLine(to: p(21, 19.5))
            path.addRoundedRect(in: r(5.5, 9, 5.5, 10.5), cornerSize: CGSize(width: 1.5 * sx, height: 1.5 * sy))
            path.move(to: p(7.2, 9))
            path.addLine(to: p(7.2, 6.8))
            path.addLine(to: p(9.3, 6.8))
            path.addLine(to: p(9.3, 9))
            path.addRoundedRect(in: r(13, 11, 5.5, 8.5), cornerSize: CGSize(width: 1.5 * sx, height: 1.5 * sy))
            path.move(to: p(14.7, 11))
            path.addLine(to: p(14.7, 9))
            path.addLine(to: p(16.8, 9))
            path.addLine(to: p(16.8, 11))

        case .ledger:
            path.addRoundedRect(in: r(4, 4, 16, 16), cornerSize: CGSize(width: 2 * sx, height: 2 * sy))
            path.move(to: p(12, 4))
            path.addLine(to: p(12, 20))
            path.move(to: p(6.5, 8.5))
            path.addLine(to: p(9.5, 8.5))
            path.move(to: p(6.5, 12))
            path.addLine(to: p(9.5, 12))
            path.move(to: p(14.5, 8.5))
            path.addLine(to: p(17.5, 8.5))
            path.move(to: p(14.5, 12))
            path.addLine(to: p(17.5, 12))

        case .essenceDrop:
            path.move(to: p(12, 3))
            path.addCurve(to: p(18.2, 14.2), control1: p(15.2, 7.6), control2: p(18.2, 10.8))
            path.addArc(center: p(12, 14.2), radius: 6.2 * sx, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            path.addCurve(to: p(12, 3), control1: p(5.8, 10.8), control2: p(8.8, 7.6))
            path.move(to: p(9.6, 14.6))
            path.addQuadCurve(to: p(11.6, 17.5), control: p(9.6, 16.6))

        case .giftBox:
            path.addRoundedRect(in: r(4.5, 9, 15, 11), cornerSize: CGSize(width: 1.5 * sx, height: 1.5 * sy))
            path.move(to: p(4, 9))
            path.addLine(to: p(20, 9))
            path.move(to: p(12, 9))
            path.addLine(to: p(12, 20))
            path.move(to: p(12, 9))
            path.addCurve(to: p(8.2, 5.2), control1: p(9.5, 8.5), control2: p(7.5, 6.8))
            path.addCurve(to: p(12, 9), control1: p(9.4, 4), control2: p(11.5, 6.4))
            path.move(to: p(12, 9))
            path.addCurve(to: p(15.8, 5.2), control1: p(14.5, 8.5), control2: p(16.5, 6.8))
            path.addCurve(to: p(12, 9), control1: p(14.6, 4), control2: p(12.5, 6.4))

        case .botanicalLeaf:
            path.move(to: p(6, 19.5))
            path.addQuadCurve(to: p(18, 4.5), control: p(10, 12))
            path.move(to: p(10.5, 13.5))
            path.addQuadCurve(to: p(6.5, 8), control: p(6.2, 12.2))
            path.addQuadCurve(to: p(10.5, 13.5), control: p(10.8, 9.5))
            path.move(to: p(13.8, 9.8))
            path.addQuadCurve(to: p(19.2, 12.2), control: p(16.5, 8.2))
            path.addQuadCurve(to: p(13.8, 9.8), control: p(16.8, 13.4))

        case .tag:
            path.move(to: p(4.5, 11.5))
            path.addLine(to: p(4.5, 5.5))
            path.addQuadCurve(to: p(5.5, 4.5), control: p(4.5, 4.5))
            path.addLine(to: p(11.5, 4.5))
            path.addLine(to: p(19.5, 12.5))
            path.addQuadCurve(to: p(19.5, 14), control: p(20.2, 13.2))
            path.addLine(to: p(14, 19.5))
            path.addQuadCurve(to: p(12.5, 19.5), control: p(13.2, 20.2))
            path.closeSubpath()
            path.addEllipse(in: r(7.5, 7.5, 2, 2))

        case .bag:
            path.addRoundedRect(in: r(5, 8, 14, 12.5), cornerSize: CGSize(width: 2 * sx, height: 2 * sy))
            path.move(to: p(8.8, 8))
            path.addArc(center: p(12, 8), radius: 3.2 * sx, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)

        case .sliders:
            path.move(to: p(4, 7))
            path.addLine(to: p(20, 7))
            path.addEllipse(in: r(7.5, 5.2, 3.6, 3.6))
            path.move(to: p(4, 12.5))
            path.addLine(to: p(20, 12.5))
            path.addEllipse(in: r(13.5, 10.7, 3.6, 3.6))
            path.move(to: p(4, 18))
            path.addLine(to: p(20, 18))
            path.addEllipse(in: r(8.5, 16.2, 3.6, 3.6))
        }

        return path
    }
}
