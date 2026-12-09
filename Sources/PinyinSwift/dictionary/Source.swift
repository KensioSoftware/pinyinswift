// The port of the data readers in pinyinjs's src/dictionary.
//
// Only the format check is here so far. Reading the tiers (KeyIndex, the
// entries and frequencies, the script tables) is not ported yet. The merge and
// build code in that directory belongs to pinyinjs's data pipeline and is not
// ported at all.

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

/// A data directory that cannot be read.
public enum DataError: Error, Equatable, Sendable {
    /// The directory has no `manifest.json`, or it is not JSON.
    case unreadableManifest(URL)
    /// `manifest.json` names a format this package does not read.
    case unsupportedFormat(Int?)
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
