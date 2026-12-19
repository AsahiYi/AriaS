import Foundation

struct BundledEngineDescriptor: Identifiable, Hashable {
    let engineId: String
    let frameworkName: String
    let displayName: String
    let isInstalled: Bool
    let binaryURL: URL?

    var id: String { engineId }
}

/// Discovers embedded dynamic engine frameworks inside `AriaS.app/Frameworks/`.
enum EngineRegistry {
    private struct KnownEngine {
        let engineId: String
        let frameworkName: String
        let displayName: String
    }

    private static let knownEngines: [KnownEngine] = [
        KnownEngine(
            engineId: "krkr",
            frameworkName: "AriaSKrKr",
            displayName: "KiriKiri2 (吉里吉里)"
        ),
        KnownEngine(
            engineId: "artemis",
            frameworkName: "AriaSArtemis",
            displayName: "Artemis Engine"
        ),
        KnownEngine(
            engineId: "siglus",
            frameworkName: "AriaSSiglus",
            displayName: "Siglus / RealLive / AVG32"
        ),
        KnownEngine(
            engineId: "ethornell",
            frameworkName: "AriaSEthornell",
            displayName: "BGI / Ethornell"
        ),
        KnownEngine(
            engineId: "fvp",
            frameworkName: "AriaSFVP",
            displayName: "FVP / Favorite"
        ),
        KnownEngine(
            engineId: "softpal",
            frameworkName: "AriaSSoftPAL",
            displayName: "SoftPAL"
        ),
        KnownEngine(
            engineId: "cmvs",
            frameworkName: "AriaSCMVS",
            displayName: "CMVS / CVNS"
        ),
        KnownEngine(
            engineId: "onscripter",
            frameworkName: "AriaSONS",
            displayName: "NScripter / ONScripter"
        ),
        KnownEngine(
            engineId: "crysirror",
            frameworkName: "AriaSUnified",
            displayName: "AriaS 2D Unified Core"
        ),
        KnownEngine(
            engineId: "leaf",
            frameworkName: "AriaSLeaf",
            displayName: "Leaf / Aquaplus"
        ),
    ]

    static func frameworkBinaryURL(named frameworkName: String) -> URL? {
        var searchRoots: [URL] = []
        if let fwRoot = Bundle.main.privateFrameworksURL {
            searchRoots.append(fwRoot)
        }
        let fallbackRoot = Bundle.main.bundleURL.appendingPathComponent("Frameworks", isDirectory: true)
        if !searchRoots.contains(fallbackRoot) {
            searchRoots.append(fallbackRoot)
        }

        for root in searchRoots {
            let candidate = root
                .appendingPathComponent("\(frameworkName).framework", isDirectory: true)
                .appendingPathComponent(frameworkName, isDirectory: false)
            if FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return nil
    }

    static func frameworkName(for engineId: String) -> String? {
        switch engineId {
        case "krkr":
            return "AriaSKrKr"
        case "artemis":
            return "AriaSArtemis"
        case "siglus", "reallive", "avg32", "uk2":
            return "AriaSSiglus"
        case "ethornell":
            return "AriaSEthornell"
        case "fvp":
            return "AriaSFVP"
        case "cmvs":
            return "AriaSCMVS"
        case "softpal":
            return "AriaSSoftPAL"
        case "onscripter", "ons":
            return "AriaSONS"
        case "leaf":
            return "AriaSLeaf"
        case "crysirror", "renpy", "catsystem2", "qlie", "advhd", "willplus",
             "system4", "system-nnn", "adv32", "circus", "livemaker", "majiro",
             "musica", "n2system", "malie", "exhibit", "rgss", "rpg2k", "wolf",
             "flash", "sugarpot", "rscript", "n-system":
            return "AriaSUnified"
        default:
            return nil
        }
    }

    static func descriptor(for engineId: String) -> BundledEngineDescriptor? {
        guard let fwName = frameworkName(for: engineId),
              let entry = knownEngines.first(where: { $0.frameworkName == fwName }) else {
            return nil
        }
        let url = frameworkBinaryURL(named: entry.frameworkName)
        return BundledEngineDescriptor(
            engineId: entry.engineId,
            frameworkName: entry.frameworkName,
            displayName: entry.displayName,
            isInstalled: url != nil,
            binaryURL: url
        )
    }

    static var allDescriptors: [BundledEngineDescriptor] {
        knownEngines.map { entry in
            let url = frameworkBinaryURL(named: entry.frameworkName)
            return BundledEngineDescriptor(
                engineId: entry.engineId,
                frameworkName: entry.frameworkName,
                displayName: entry.displayName,
                isInstalled: url != nil,
                binaryURL: url
            )
        }
    }
}
