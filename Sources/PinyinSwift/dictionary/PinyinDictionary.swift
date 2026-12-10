// The port of pinyinjs's src/dictionary/dictionary.ts and the reading half of
// dictionary-readings.ts.

import Foundation

/// A dictionary tier, loaded and ready to convert with.
///
/// Loading reads the tier's three files and scans them for separators.
/// Nothing is parsed beyond that: each word's entry is decoded when a
/// conversion first asks about it. A loaded dictionary is immutable and
/// `Sendable`, so load each tier once and share the instance.
///
/// ```swift
/// let dictionary = try PinyinDictionary(tier: .standard)
/// dictionary.convert("你好") // "nǐ hǎo"
/// ```
///
/// pinyinjs calls this `Dictionary`.
public final class PinyinDictionary: Sendable {
    /// The tier the files were read as.
    public let tier: Tier

    private let index: KeyIndex
    private let lines: EntryLines
    private let frequencies: FrequencyTable

    /// Load a tier bundled with the package.
    ///
    /// The package bundles ``Tier/core`` and ``Tier/standard``. Load
    /// ``Tier/full`` with ``init(tier:directory:)``.
    public convenience init(tier: Tier) throws {
        guard tier.isBundled else {
            throw DataError.tierNotBundled(tier)
        }
        try self.init(tier: tier, directory: BundledData.directory)
    }

    /// Load a tier from a data directory laid out as pinyinjs's `data/`.
    ///
    /// The directory's `manifest.json` must state the data format this
    /// package reads, ``supportedDataFormat``.
    public convenience init(tier: Tier, directory: URL) throws {
        _ = try DataManifest.read(in: directory)
        let files = tierFiles(tier)
        func read(_ name: String) throws -> Data {
            let url = directory.appendingPathComponent(name)
            do {
                return try Data(contentsOf: url, options: .mappedIfSafe)
            } catch {
                throw DataError.unreadableFile(url)
            }
        }
        self.init(
            tier: tier,
            keys: try read(files.keys),
            entries: try read(files.entries),
            frequencies: try read(files.frequencies)
        )
    }

    /// Wrap a tier's three files as they were read.
    init(tier: Tier, keys: Data, entries: Data, frequencies: Data) {
        self.tier = tier
        index = KeyIndex(units: Array(String(decoding: keys, as: UTF8.self).utf16))
        lines = EntryLines(bytes: [UInt8](entries))
        self.frequencies = FrequencyTable(packed: [UInt8](frequencies), size: index.size)
    }

    /// How many words the dictionary holds, counting each script's key.
    public var size: Int {
        index.size
    }

    /// The word at a position in key order, or the empty string where there
    /// is none.
    public func wordAt(_ at: Int) -> String {
        index.keyAt(at)
    }

    /// The frequency bucket of the word at a position, 0 rarest to 15
    /// commonest.
    public func frequencyAt(_ at: Int) -> Int {
        frequencies.bucketOf(at)
    }

    /// The frequency bucket of a word under either script, or `nil` where the
    /// dictionary lacks it.
    public func frequencyOf(_ word: String) -> Int? {
        let found = index.lookup(toCanonicalGlyphs(word))
        return found.isKey ? frequencies.bucketOf(found.index) : nil
    }

    /// Whether any word begins with this text. An exact match counts.
    public func hasPrefix(_ text: String) -> Bool {
        index.hasPrefix(toCanonicalGlyphs(text))
    }

    /// The entry for a word under either script, or `nil`.
    ///
    /// A 繁體 word written in Hong Kong's glyph forms is normalised to the
    /// Taiwan-standard forms the keys are built from, so 裏面 finds the entry
    /// for 裡面. The entry names the canonical spelling.
    public func lookup(_ word: String) -> WordEntry? {
        let canonical = toCanonicalGlyphs(word)
        let found = index.lookup(canonical)
        guard found.isKey else {
            return nil
        }
        return decodeEntry(
            canonical,
            lines.columnsAt(found.index),
            { self.storedReadingOf($0) },
            frequencies.costOf(found.index)
        )
    }

    /// Every reading a single character is known to take, most likely first.
    public func readingsOf(_ character: String) -> [[Syllable]] {
        guard let entry = lookup(character) else {
            return []
        }
        let found = index.lookup(toCanonicalGlyphs(character))
        return [entry.reading] + alternateReadings(found.index)
    }

    /// A cursor over every key's reading, in key order.
    func readingsInOrder() -> DictionaryReadings {
        DictionaryReadings(index, lines)
    }

    /// The stored reading of a key, or `nil` when it is not a key.
    private func storedReadingOf(_ word: String) -> String? {
        let found = index.lookup(word)
        return found.isKey ? (lines.columnsAt(found.index).first ?? "") : nil
    }

    /// The other readings recorded on a line, after the one the entry names.
    private func alternateReadings(_ at: Int) -> [[Syllable]] {
        (lines.columnsAt(at)[js: 4] ?? "")
            .split(separator: ",", omittingEmptySubsequences: false)
            .compactMap { decodeReading(String($0)) }
    }
}
