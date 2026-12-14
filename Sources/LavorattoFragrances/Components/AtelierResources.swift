import AppKit
import Foundation
import LavorattoCore

@MainActor
enum AtelierResources {
    private static var cache: [String: NSImage] = [:]

    private static let resourceBundleName = "LavorattoFragrances_LavorattoFragrances.bundle"

    private static let candidateBundles: [Bundle] = {
        var urls: [URL] = []
        if let resourceURL = Bundle.main.resourceURL {
            urls.append(resourceURL.appendingPathComponent(resourceBundleName))
        }
        urls.append(Bundle.main.bundleURL.appendingPathComponent(resourceBundleName))
        if let execDir = Bundle.main.executableURL?.deletingLastPathComponent() {
            urls.append(execDir.appendingPathComponent(resourceBundleName))
        }

        var list: [Bundle] = []
        for url in urls {
            if let bundle = Bundle(url: url), !list.contains(where: { $0.bundleURL == bundle.bundleURL }) {
                list.append(bundle)
            }
        }
        list.append(Bundle.main)
        return list
    }()

    static func image(named name: String) -> NSImage? {
        if let cached = cache[name] {
            return cached
        }

        let extensions = ["jpg", "jpeg", "png"]
        let subdirs: [String?] = [nil, "Images", "Resources/Images"]

        for bundle in candidateBundles {
            for sub in subdirs {
                for ext in extensions {
                    if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: sub),
                       let loaded = NSImage(contentsOf: url) {
                        cache[name] = loaded
                        return loaded
                    }
                }
            }
        }
        return nil
    }

    static func defaultArtwork(for productType: ProductType) -> NSImage? {
        switch productType {
        case .homeSpray:
            return image(named: "art_homespray")
        case .perfume:
            return image(named: "art_perfume")
        case .diffuser:
            return image(named: "art_diffuser")
        case .kit:
            return image(named: "art_kit")
        case .candle, .other:
            return image(named: "atelier_hero")
        }
    }
}
