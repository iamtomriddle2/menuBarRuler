import Foundation

/// Published panel specifications for a Mac's built-in display.
struct DisplaySpec: Equatable, Sendable {
    let modelName: String
    let nativeWidthPixels: Double
    let nativeHeightPixels: Double
    let ppi: Double
    let hasNotch: Bool

    /// Physical width of the full native panel in millimeters.
    var physicalWidthMM: Double {
        nativeWidthPixels / ppi * 25.4
    }

    /// Physical height of the full native panel in millimeters.
    var physicalHeightMM: Double {
        nativeHeightPixels / ppi * 25.4
    }

    /// Native aspect ratio (width / height) of the physical panel.
    var nativeAspectRatio: Double {
        nativeWidthPixels / nativeHeightPixels
    }
}

/// Lookup table mapping Apple Silicon `hw.model` identifiers to built-in display specs.
enum MacModelSpecs {
    static let table: [String: DisplaySpec] = [
        // MARK: - MacBook Air (M1–M5)
        "MacBookAir10,1": DisplaySpec(modelName: "MacBook Air (13-inch, M1)", nativeWidthPixels: 2560, nativeHeightPixels: 1600, ppi: 227, hasNotch: false),
        "Mac14,2": DisplaySpec(modelName: "MacBook Air (13-inch, M2)", nativeWidthPixels: 2560, nativeHeightPixels: 1664, ppi: 224, hasNotch: true),
        "Mac14,15": DisplaySpec(modelName: "MacBook Air (15-inch, M2)", nativeWidthPixels: 2880, nativeHeightPixels: 1864, ppi: 224, hasNotch: true),
        "Mac15,12": DisplaySpec(modelName: "MacBook Air (13-inch, M3)", nativeWidthPixels: 2560, nativeHeightPixels: 1664, ppi: 224, hasNotch: true),
        "Mac15,13": DisplaySpec(modelName: "MacBook Air (15-inch, M3)", nativeWidthPixels: 2880, nativeHeightPixels: 1864, ppi: 224, hasNotch: true),
        "Mac16,12": DisplaySpec(modelName: "MacBook Air (13-inch, M4)", nativeWidthPixels: 2560, nativeHeightPixels: 1664, ppi: 224, hasNotch: true),
        "Mac16,13": DisplaySpec(modelName: "MacBook Air (15-inch, M4)", nativeWidthPixels: 2880, nativeHeightPixels: 1864, ppi: 224, hasNotch: true),
        "Mac17,3": DisplaySpec(modelName: "MacBook Air (13-inch, M5)", nativeWidthPixels: 2560, nativeHeightPixels: 1664, ppi: 224, hasNotch: true),
        "Mac17,4": DisplaySpec(modelName: "MacBook Air (15-inch, M5)", nativeWidthPixels: 2880, nativeHeightPixels: 1864, ppi: 224, hasNotch: true),

        // MARK: - MacBook Pro 13-inch (M1–M2)
        "MacBookPro17,1": DisplaySpec(modelName: "MacBook Pro (13-inch, M1)", nativeWidthPixels: 2560, nativeHeightPixels: 1600, ppi: 227, hasNotch: false),
        "Mac14,7": DisplaySpec(modelName: "MacBook Pro (13-inch, M2)", nativeWidthPixels: 2560, nativeHeightPixels: 1600, ppi: 227, hasNotch: false),

        // MARK: - MacBook Pro 14-inch (M1–M5, Liquid Retina XDR)
        "MacBookPro18,3": DisplaySpec(modelName: "MacBook Pro (14-inch, M1 Pro)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "MacBookPro18,4": DisplaySpec(modelName: "MacBook Pro (14-inch, M1 Max)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac14,9": DisplaySpec(modelName: "MacBook Pro (14-inch, M2 Pro)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac14,5": DisplaySpec(modelName: "MacBook Pro (14-inch, M2 Max)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac15,3": DisplaySpec(modelName: "MacBook Pro (14-inch, M3)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac15,6": DisplaySpec(modelName: "MacBook Pro (14-inch, M3 Pro)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac15,10": DisplaySpec(modelName: "MacBook Pro (14-inch, M3 Max)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac15,8": DisplaySpec(modelName: "MacBook Pro (14-inch, M3 Max)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac16,1": DisplaySpec(modelName: "MacBook Pro (14-inch, M4)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac16,8": DisplaySpec(modelName: "MacBook Pro (14-inch, M4 Pro)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac16,6": DisplaySpec(modelName: "MacBook Pro (14-inch, M4 Max)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac17,2": DisplaySpec(modelName: "MacBook Pro (14-inch, M5)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac17,9": DisplaySpec(modelName: "MacBook Pro (14-inch, M5 Pro)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),
        "Mac17,7": DisplaySpec(modelName: "MacBook Pro (14-inch, M5 Max)", nativeWidthPixels: 3024, nativeHeightPixels: 1964, ppi: 254, hasNotch: true),

        // MARK: - MacBook Pro 16-inch (M1–M5, Liquid Retina XDR)
        "MacBookPro18,1": DisplaySpec(modelName: "MacBook Pro (16-inch, M1 Pro)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "MacBookPro18,2": DisplaySpec(modelName: "MacBook Pro (16-inch, M1 Max)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac14,10": DisplaySpec(modelName: "MacBook Pro (16-inch, M2 Pro)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac14,6": DisplaySpec(modelName: "MacBook Pro (16-inch, M2 Max)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac15,7": DisplaySpec(modelName: "MacBook Pro (16-inch, M3 Pro)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac15,11": DisplaySpec(modelName: "MacBook Pro (16-inch, M3 Max)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac15,9": DisplaySpec(modelName: "MacBook Pro (16-inch, M3 Max)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac16,7": DisplaySpec(modelName: "MacBook Pro (16-inch, M4 Pro)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac16,5": DisplaySpec(modelName: "MacBook Pro (16-inch, M4 Max)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac17,8": DisplaySpec(modelName: "MacBook Pro (16-inch, M5 Pro)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),
        "Mac17,6": DisplaySpec(modelName: "MacBook Pro (16-inch, M5 Max)", nativeWidthPixels: 3456, nativeHeightPixels: 2234, ppi: 254, hasNotch: true),

        // MARK: - MacBook Pro PROLED XDR (M5 Pro/Max, Nov 2026)
        "Mac17,13": DisplaySpec(modelName: "MacBook Pro (14-inch PROLED XDR, M5 Pro)", nativeWidthPixels: 3024, nativeHeightPixels: 1986, ppi: 254, hasNotch: false),
        "Mac17,11": DisplaySpec(modelName: "MacBook Pro (14-inch PROLED XDR, M5 Max)", nativeWidthPixels: 3024, nativeHeightPixels: 1986, ppi: 254, hasNotch: false),
        "Mac17,12": DisplaySpec(modelName: "MacBook Pro (16-inch PROLED XDR, M5 Pro)", nativeWidthPixels: 3472, nativeHeightPixels: 2266, ppi: 254, hasNotch: false),
        "Mac17,10": DisplaySpec(modelName: "MacBook Pro (16-inch PROLED XDR, M5 Max)", nativeWidthPixels: 3472, nativeHeightPixels: 2266, ppi: 254, hasNotch: false),

        // MARK: - iMac 24-inch (M1, M3, M4, M6)
        "iMac21,2": DisplaySpec(modelName: "iMac (24-inch, M1, 2-port)", nativeWidthPixels: 4480, nativeHeightPixels: 2520, ppi: 218, hasNotch: false),
        "iMac21,1": DisplaySpec(modelName: "iMac (24-inch, M1, 4-port)", nativeWidthPixels: 4480, nativeHeightPixels: 2520, ppi: 218, hasNotch: false),
        "Mac15,4": DisplaySpec(modelName: "iMac (24-inch, M3, 2-port)", nativeWidthPixels: 4480, nativeHeightPixels: 2520, ppi: 218, hasNotch: false),
        "Mac15,5": DisplaySpec(modelName: "iMac (24-inch, M3, 4-port)", nativeWidthPixels: 4480, nativeHeightPixels: 2520, ppi: 218, hasNotch: false),
        "Mac16,2": DisplaySpec(modelName: "iMac (24-inch, M4, 2-port)", nativeWidthPixels: 4480, nativeHeightPixels: 2520, ppi: 218, hasNotch: false),
        "Mac16,3": DisplaySpec(modelName: "iMac (24-inch, M4, 4-port)", nativeWidthPixels: 4480, nativeHeightPixels: 2520, ppi: 218, hasNotch: false),
        "Mac18,2": DisplaySpec(modelName: "iMac (24-inch, M6)", nativeWidthPixels: 4480, nativeHeightPixels: 2520, ppi: 218, hasNotch: false)
    ]

    /// Returns the display specification for a given `hw.model` string, if known.
    static func spec(for modelIdentifier: String) -> DisplaySpec? {
        table[modelIdentifier]
    }

    /// Reads the running Mac's model identifier via `sysctlbyname("hw.model")`.
    static func currentModelIdentifier() -> String? {
        var size = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 0 else {
            return nil
        }

        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0 else {
            return nil
        }

        let bytes = buffer.prefix(while: { $0 != 0 }).map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }
}
