// The port of pinyinjs's src/dictionary/source.ts: where a tier's files are
// and the check that they are in a format this package reads.
//
// The merge and build code in pinyinjs's src/dictionary belongs to its data
// pipeline and is not ported.

import Foundation

/// The version of the data files' encoding that this package reads.
///
/// It matches `format` in `manifest.json` and `DATA_FORMAT` in pinyinjs's
/// `src/dictionary/source.ts`. A data directory with any other number is
/// refused.
public let supportedDataFormat = 1

/// A dictionary tier, smallest first.
public enum Tier: String, CaseIterable, Sendable {
    case core
    case standard
    case full

    /// Whether the package bundles this tier as a resource.
    ///
    /// `full` is about 9.4 MB, so an app that wants it ships the files itself.
    public var isBundled: Bool {
        self != .full
    }
}

/// The names of the three files a tier is made of.
func tierFiles(_ tier: Tier) -> (keys: String, entries: String, frequencies: String) {
    ("\(tier.rawValue).keys", "\(tier.rawValue).entries", "\(tier.rawValue).freq")
}

/// A data directory that cannot be read.
public enum DataError: Error, Equatable, Sendable, CustomStringConvertible {
    /// The directory has no `manifest.json`, or it is not JSON.
    case unreadableManifest(URL)
    /// `manifest.json` names a format this package does not read.
    case unsupportedFormat(Int?)
    /// One of a tier's files is missing or cannot be read.
    case unreadableFile(URL)
    /// The tier is not bundled with the package, so it has to be loaded from
    /// a directory.
    case tierNotBundled(Tier)

    public var description: String {
        switch self {
        case .unreadableManifest(let url):
            "Cannot read the data manifest at \(url.path)."
        case .unsupportedFormat(let format):
            "The data is in format \(format.map(String.init) ?? "none"), and this version of "
                + "PinyinSwift reads format \(supportedDataFormat). Use data from a pinyinjs "
                + "release that writes format \(supportedDataFormat)."
        case .unreadableFile(let url):
            "Cannot read the data file at \(url.path)."
        case .tierNotBundled(let tier):
            "The \(tier.rawValue) tier is not bundled with PinyinSwift. Load it with "
                + "PinyinDictionary(tier:directory:)."
        }
    }
}

/// The part of `manifest.json` that says how to read the rest.
struct DataManifest: Decodable, Sendable {
    let format: Int?

    /// Read the manifest in a data directory and check its format.
    static func read(in directory: URL) throws -> DataManifest {
        let url = directory.appendingPathComponent("manifest.json")
        let manifest: DataManifest
        do {
            manifest = try JSONDecoder().decode(DataManifest.self, from: Data(contentsOf: url))
        } catch {
            throw DataError.unreadableManifest(url)
        }
        guard manifest.format == supportedDataFormat else {
            throw DataError.unsupportedFormat(manifest.format)
        }
        return manifest
    }
}

/// The data files bundled with the package.
enum BundledData {
    /// The directory holding the bundled tiers, `script.map` and
    /// `manifest.json`.
    static var directory: URL {
        Bundle.module.url(forResource: "data", withExtension: nil)!
    }
}
