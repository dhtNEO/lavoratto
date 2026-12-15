import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
enum AtelierImageProcessor {
    static func compress(
        _ image: NSImage,
        maxDimension: CGFloat = 900,
        quality: CGFloat = 0.80
    ) -> Data? {
        var proposed = NSRect(origin: .zero, size: image.size)
        let cgImage = image.cgImage(forProposedRect: &proposed, context: nil, hints: nil)
        let fallbackW = image.size.width.isFinite ? max(0, image.size.width) : 0
        let fallbackH = image.size.height.isFinite ? max(0, image.size.height) : 0
        let srcWidth = CGFloat(cgImage?.width ?? Int(min(16384.0, fallbackW)))
        let srcHeight = CGFloat(cgImage?.height ?? Int(min(16384.0, fallbackH)))
        guard srcWidth > 0, srcHeight > 0 else { return nil }

        let largestSide = max(srcWidth, srcHeight)
        let scale = largestSide > maxDimension ? (maxDimension / largestSide) : 1.0
        let targetW = max(1, Int((srcWidth * scale).rounded()))
        let targetH = max(1, Int((srcHeight * scale).rounded()))

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: targetW,
            pixelsHigh: targetH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ), let ctx = NSGraphicsContext(bitmapImageRep: rep) else {
            return nil
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ctx
        ctx.imageInterpolation = .high
        NSColor.white.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: targetW, height: targetH)).fill()
        if let cgImage {
            ctx.cgContext.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetW, height: targetH))
        } else {
            image.draw(in: NSRect(x: 0, y: 0, width: targetW, height: targetH))
        }
        NSGraphicsContext.restoreGraphicsState()

        return rep.representation(using: .jpeg, properties: [.compressionFactor: quality])
    }

    static func compress(data: Data, maxDimension: CGFloat = 900, quality: CGFloat = 0.78) -> Data? {
        guard let image = NSImage(data: data) else { return nil }
        return compress(image, maxDimension: maxDimension, quality: quality)
    }

    static func pasteImageDataFromClipboard() -> Data? {
        let pasteboard = NSPasteboard.general
        if let image = NSImage(pasteboard: pasteboard),
           let compressed = compress(image) {
            return compressed
        }
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] {
            for url in urls {
                if let data = try? Data(contentsOf: url),
                   let compressed = compress(data: data) {
                    return compressed
                }
            }
        }
        return nil
    }

    nonisolated static func loadDroppedImage(
        from providers: [NSItemProvider],
        completion: @escaping @Sendable @MainActor (Data?) -> Void
    ) -> Bool {
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
                    guard let data else {
                        Task { @MainActor in completion(nil) }
                        return
                    }
                    Task { @MainActor in
                        completion(compress(data: data))
                    }
                }
                return true
            }
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    let fileData: Data?
                    if let urlData = item as? Data,
                       let url = URL(dataRepresentation: urlData, relativeTo: nil) {
                        fileData = try? Data(contentsOf: url)
                    } else if let url = item as? URL {
                        fileData = try? Data(contentsOf: url)
                    } else {
                        fileData = nil
                    }
                    Task { @MainActor in
                        guard let fileData else {
                            completion(nil)
                            return
                        }
                        completion(compress(data: fileData))
                    }
                }
                return true
            }
        }
        return false
    }
}

/// Renders product/kit photo when available, or purely the delicate fine-line glyph (never a grey empty box).
struct ProductPhotoThumb: View {
    let imageData: Data?
    let fallbackGlyph: AtelierGlyph
    var size: CGFloat = 38
    var cornerRadius: CGFloat = 8
    var glyphColor: Color = AtelierTheme.accent
    var showBackgroundForGlyph: Bool = false

    var body: some View {
        if let imageData, let nsImage = NSImage(data: imageData) {
            Image(nsImage: nsImage)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(AtelierTheme.hairline, lineWidth: 0.75)
                )
        } else if showBackgroundForGlyph {
            AtelierIcon(fallbackGlyph, size: size * 0.48, color: glyphColor)
                .frame(width: size, height: size)
                .background(Circle().fill(AtelierTheme.surfaceSubtle))
        } else {
            AtelierIcon(fallbackGlyph, size: size * 0.48, color: glyphColor)
                .frame(width: size, height: size)
        }
    }
}

/// Quiet optional photo selector supporting File Picker, Drag & Drop, and Cmd+V paste.
struct ProductPhotoControl: View {
    @Binding var imageData: Data?
    var previewSize: CGFloat = 64

    @State private var showFileImporter = false
    @State private var isDropTargeted = false
    @State private var isPreviewHovered = false

    var body: some View {
        HStack(spacing: 14) {
            if let imageData, let nsImage = NSImage(data: imageData) {
                Button {
                    showFileImporter = true
                } label: {
                    ZStack {
                        Image(nsImage: nsImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: previewSize, height: previewSize)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        if isPreviewHovered {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.black.opacity(0.42))
                                .frame(width: previewSize, height: previewSize)
                            VStack(spacing: 2) {
                                Image(systemName: "photo")
                                    .font(.system(size: 13, weight: .medium))
                                Text("Trocar")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundStyle(Color.white)
                        }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(isDropTargeted ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: isDropTargeted ? 1.5 : 0.8)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .onHover { isPreviewHovered = $0 }
                .help("Clique na foto para trocar")

                VStack(alignment: .leading, spacing: 6) {
                    Text("Foto do produto")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AtelierTheme.inkPrimary)
                    HStack(spacing: 8) {
                        Button("Trocar") { showFileImporter = true }
                            .buttonStyle(AtelierQuietButtonStyle())
                        Button("Colar ⌘V") { pasteFromClipboard() }
                            .buttonStyle(AtelierQuietButtonStyle())
                            .keyboardShortcut("v", modifiers: .command)
                        Button("Remover") {
                            self.imageData = nil
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .font(.caption)
                        .foregroundStyle(AtelierTheme.inkSecondary)
                    }
                }
            } else {
                HStack(spacing: 12) {
                    HStack(spacing: 12) {
                        AtelierIcon(.flacon, size: 17, color: AtelierTheme.inkSecondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Adicionar foto (opcional)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AtelierTheme.inkPrimary)
                            Text("Clique para escolher, arraste aqui ou cole com ⌘V")
                                .font(.caption2)
                                .foregroundStyle(AtelierTheme.inkSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { showFileImporter = true }

                    Button("Colar ⌘V") { pasteFromClipboard() }
                        .buttonStyle(AtelierQuietButtonStyle())
                        .keyboardShortcut("v", modifiers: .command)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isDropTargeted ? AtelierTheme.accentTint : AtelierTheme.surfaceSubtle)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isDropTargeted ? AtelierTheme.accent : AtelierTheme.hairline, lineWidth: isDropTargeted ? 1.4 : 0.8)
                )
            }
        }
        .onDrop(of: [.image, .fileURL], isTargeted: $isDropTargeted) { providers in
            AtelierImageProcessor.loadDroppedImage(from: providers) { compressed in
                if let compressed {
                    self.imageData = compressed
                }
            }
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.image]) { result in
            if case .success(let url) = result {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                if let raw = try? Data(contentsOf: url),
                   let compressed = AtelierImageProcessor.compress(data: raw) {
                    self.imageData = compressed
                }
            }
        }
    }

    private func pasteFromClipboard() {
        if let pasted = AtelierImageProcessor.pasteImageDataFromClipboard() {
            imageData = pasted
        }
    }
}
