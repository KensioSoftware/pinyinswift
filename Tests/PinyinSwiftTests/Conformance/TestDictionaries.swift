import Foundation
import PinyinSwift

/// The dictionary tiers the conformance suites run against, each loaded once.
///
/// `core` and `standard` are bundled with the package. `full` is read from
/// `.pinyinjs/data`, where `scripts/fetch-data.sh` writes it, or from the
/// directory the `PINYINSWIFT_DATA` environment variable names.
enum TestDictionaries {
    static var dataDirectory: URL {
        if let path = ProcessInfo.processInfo.environment["PINYINSWIFT_DATA"] {
            return URL(fileURLWithPath: path)
        }
        return ConformanceFile.repositoryRoot.appendingPathComponent(".pinyinjs/data")
    }

    private static let core = Result { try PinyinDictionary(tier: .core) }
    private static let standard = Result { try PinyinDictionary(tier: .standard) }
    private static let full = Result { try PinyinDictionary(tier: .full, directory: dataDirectory) }

    /// Whether a suite's tier can be loaded. A suite without one needs none.
    static func hasTier(_ name: String?) -> Bool {
        guard let name else {
            return true
        }
        guard let tier = Tier(rawValue: name) else {
            return false
        }
        if tier.isBundled {
            return true
        }
        return FileManager.default.fileExists(
            atPath: dataDirectory.appendingPathComponent("\(tier.rawValue).keys").path)
    }

    static func dictionary(_ name: String) throws -> PinyinDictionary {
        switch Tier(rawValue: name) {
        case .core: try core.get()
        case .standard: try standard.get()
        case .full: try full.get()
        case nil: throw ArgumentError(expected: "a known tier, not \(name)", at: -1)
        }
    }
}
