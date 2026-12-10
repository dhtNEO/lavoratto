#!/usr/bin/env swift
import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate-icon.swift <output-icns-file>\n", stderr)
    exit(1)
}

let outputICNS = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: outputICNS.deletingLastPathComponent(), withIntermediateDirectories: true)

func renderIcon(size: Int) -> Data {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        fatalError("No CGContext")
    }

    // Warm linen macOS rounded tile
    let inset = s * 0.06
    let cardRect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let corner = s * 0.22
    let cardPath = CGPath(roundedRect: cardRect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.saveGState()
    ctx.addPath(cardPath)
    ctx.clip()

    let bgColors = [
        NSColor(srgbRed: 0.985, green: 0.968, blue: 0.945, alpha: 1.0).cgColor,
        NSColor(srgbRed: 0.949, green: 0.914, blue: 0.882, alpha: 1.0).cgColor
    ] as CFArray
    let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 1])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])

    // Subtle champagne editorial inner frame + oval crest halo
    let innerInset = s * 0.125
    let innerRect = CGRect(x: innerInset, y: innerInset, width: s - innerInset * 2, height: s - innerInset * 2)
    let innerPath = CGPath(roundedRect: innerRect, cornerWidth: s * 0.16, cornerHeight: s * 0.16, transform: nil)
    ctx.setStrokeColor(NSColor(srgbRed: 0.78, green: 0.69, blue: 0.56, alpha: 0.48).cgColor)
    ctx.setLineWidth(max(0.8, s * 0.008))
    ctx.addPath(innerPath)
    ctx.strokePath()

    // Oval champagne crest ring framing the flacon
    let wreathRect = CGRect(x: s * 0.21, y: s * 0.16, width: s * 0.58, height: s * 0.68)
    ctx.setStrokeColor(NSColor(srgbRed: 0.73, green: 0.61, blue: 0.44, alpha: 0.35).cgColor)
    ctx.setLineWidth(max(0.8, s * 0.009))
    ctx.strokeEllipse(in: wreathRect)

    // Thin botanical stem & two minimal leaves behind flacon
    ctx.saveGState()
    ctx.setStrokeColor(NSColor(srgbRed: 0.42, green: 0.53, blue: 0.45, alpha: 0.72).cgColor)
    ctx.setLineWidth(max(1.0, s * 0.015))
    ctx.setLineCap(.round)
    let stem = CGMutablePath()
    stem.move(to: CGPoint(x: s * 0.56, y: s * 0.30))
    stem.addQuadCurve(to: CGPoint(x: s * 0.74, y: s * 0.71), control: CGPoint(x: s * 0.67, y: s * 0.52))
    ctx.addPath(stem)
    ctx.strokePath()

    ctx.setFillColor(NSColor(srgbRed: 0.44, green: 0.56, blue: 0.47, alpha: 0.62).cgColor)
    let leaf1 = CGMutablePath()
    leaf1.move(to: CGPoint(x: s * 0.65, y: s * 0.52))
    leaf1.addQuadCurve(to: CGPoint(x: s * 0.77, y: s * 0.58), control: CGPoint(x: s * 0.72, y: s * 0.49))
    leaf1.addQuadCurve(to: CGPoint(x: s * 0.65, y: s * 0.52), control: CGPoint(x: s * 0.72, y: s * 0.60))
    ctx.addPath(leaf1)
    ctx.fillPath()
    ctx.restoreGState()

    // Minimalist glass flacon body (translucent dusty rose)
    let bottleRect = CGRect(x: s * 0.31, y: s * 0.22, width: s * 0.38, height: s * 0.38)
    let bottlePath = CGPath(roundedRect: bottleRect, cornerWidth: s * 0.06, cornerHeight: s * 0.06, transform: nil)
    let bottleColors = [
        NSColor(srgbRed: 0.78, green: 0.49, blue: 0.54, alpha: 0.86).cgColor,
        NSColor(srgbRed: 0.67, green: 0.38, blue: 0.44, alpha: 0.92).cgColor
    ] as CFArray
    let bottleGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bottleColors, locations: [0, 1])!
    ctx.saveGState()
    ctx.addPath(bottlePath)
    ctx.clip()
    ctx.drawLinearGradient(bottleGrad, start: CGPoint(x: s * 0.31, y: s * 0.60), end: CGPoint(x: s * 0.69, y: s * 0.22), options: [])
    ctx.restoreGState()

    // Crisp glass outline
    ctx.setStrokeColor(NSColor(srgbRed: 0.55, green: 0.31, blue: 0.36, alpha: 0.45).cgColor)
    ctx.setLineWidth(max(0.8, s * 0.01))
    ctx.addPath(bottlePath)
    ctx.strokePath()

    // Ivory cotton-paper label
    let labelRect = CGRect(x: s * 0.37, y: s * 0.30, width: s * 0.26, height: s * 0.21)
    let labelPath = CGPath(roundedRect: labelRect, cornerWidth: s * 0.015, cornerHeight: s * 0.015, transform: nil)
    ctx.setFillColor(NSColor(srgbRed: 0.99, green: 0.98, blue: 0.955, alpha: 0.97).cgColor)
    ctx.addPath(labelPath)
    ctx.fillPath()

    // Editorial serif L monogram
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont(name: "Georgia", size: s * 0.115) ?? NSFont.systemFont(ofSize: s * 0.115, weight: .regular),
        .foregroundColor: NSColor(srgbRed: 0.21, green: 0.15, blue: 0.17, alpha: 1.0),
        .paragraphStyle: paragraph
    ]
    NSAttributedString(string: "L", attributes: attrs)
        .draw(in: CGRect(x: s * 0.37, y: s * 0.325, width: s * 0.26, height: s * 0.16))

    // Slender collar & faceted champagne stopper
    ctx.setFillColor(NSColor(srgbRed: 0.77, green: 0.65, blue: 0.46, alpha: 1.0).cgColor)
    ctx.fill(CGRect(x: s * 0.445, y: s * 0.60, width: s * 0.11, height: s * 0.055))

    let capRect = CGRect(x: s * 0.405, y: s * 0.655, width: s * 0.19, height: s * 0.115)
    let capPath = CGPath(roundedRect: capRect, cornerWidth: s * 0.025, cornerHeight: s * 0.025, transform: nil)
    let capColors = [
        NSColor(srgbRed: 0.87, green: 0.77, blue: 0.59, alpha: 1.0).cgColor,
        NSColor(srgbRed: 0.69, green: 0.55, blue: 0.36, alpha: 1.0).cgColor
    ] as CFArray
    let capGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: capColors, locations: [0, 1])!
    ctx.saveGState()
    ctx.addPath(capPath)
    ctx.clip()
    ctx.drawLinearGradient(capGrad, start: CGPoint(x: s * 0.405, y: s * 0.77), end: CGPoint(x: s * 0.595, y: s * 0.655), options: [])
    ctx.restoreGState()

    ctx.restoreGState()

    // Delicate outer hairline
    ctx.setStrokeColor(NSColor(srgbRed: 0.84, green: 0.78, blue: 0.72, alpha: 0.85).cgColor)
    ctx.setLineWidth(max(1.0, s * 0.011))
    ctx.addPath(cardPath)
    ctx.strokePath()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let chunksSpec: [(String, Int)] = [
    ("ic11", 32),
    ("ic12", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

var bodyData = Data()
var cachedPNGs: [Int: Data] = [:]

for (osType, px) in chunksSpec {
    let png = cachedPNGs[px] ?? renderIcon(size: px)
    cachedPNGs[px] = png

    let typeBytes = osType.data(using: .ascii)!
    precondition(typeBytes.count == 4)
    var chunkLength = UInt32(8 + png.count).bigEndian
    bodyData.append(typeBytes)
    withUnsafeBytes(of: &chunkLength) { bodyData.append(contentsOf: $0) }
    bodyData.append(png)
}

var icnsData = Data("icns".utf8)
var totalLength = UInt32(8 + bodyData.count).bigEndian
withUnsafeBytes(of: &totalLength) { icnsData.append(contentsOf: $0) }
icnsData.append(bodyData)

try icnsData.write(to: outputICNS)
