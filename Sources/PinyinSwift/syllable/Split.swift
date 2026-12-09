// The port of pinyinjs's src/syllable/split.ts.

/// The characters that mark a syllable boundary: the apostrophe of Xī'ān (in
/// three forms) and the hyphen of a reduplicated word or a 成语 written 2+2.
private let syllableSeparators: Set<UInt16> = Set("'’‘-".utf16)

/// Split a written pinyin word into its syllables.
///
/// Apostrophes and hyphens mark boundaries and are dropped. Returns `nil` when
/// the word cannot be read as syllables.
public func splitSyllables(_ word: String) -> [String]? {
    var syllables: [String] = []
    for run in word.utf16.split(whereSeparator: syllableSeparators.contains) {
        guard let segmented = segmentRun(String(decoding: run, as: UTF16.self)) else {
            return nil
        }
        syllables += segmented
    }
    return syllables.isEmpty ? nil : syllables
}

/// Read a written pinyin word into its syllables.
///
/// Returns `nil` when the word cannot be read as syllables.
public func readWord(_ word: String) -> [Syllable]? {
    guard let spellings = splitSyllables(word) else {
        return nil
    }
    var syllables: [Syllable] = []
    for spelling in spellings {
        guard let syllable = readSyllable(spelling) else {
            return nil
        }
        syllables.append(syllable)
    }
    return syllables
}
