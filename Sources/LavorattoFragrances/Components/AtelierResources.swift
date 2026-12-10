import AppKit
import Foundation
import LavorattoCore

@MainActor
enum AtelierResources {
    private static var cache: [String: NSImage] = [:]

    static func image(named name: String) -> NSImage? {
        if let cached = cache[name] {
            return cached
        }

        let candidateBundles: [Bundle] = {
            var list: [Bundle] = [Bundle.module]
            if let resourceURL = Bundle.main.resourceURL?
                .appendingPathComponent("LavorattoFragrances_LavorattoFragrances.bundle"),
               let nestedBundle = Bundle(url: resourceURL) {
                list.append(nestedBundle)
            }
            list.append(Bundle.main)
            return list
        }()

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
