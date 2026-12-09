// The reading half of pinyinjs's src/dictionary/artifact-format.ts.

/// Separator between the alternate readings of a character.
let alternateSeparator = ","

/// The flag marking a proper noun.
let properNounFlag = "p"

/// Read a tone-numbered reading back, or `nil` if any syllable is malformed.
func decodeReading(_ text: String) -> [Syllable]? {
    if text.isEmpty {
        return nil
    }
    var syllables: [Syllable] = []
    for token in text.split(separator: " ", omittingEmptySubsequences: false) {
        guard let syllable = readSyllable(String(token)) else {
            return nil
        }
        syllables.append(syllable)
    }
    return syllables
}

/// Read alternate readings back, dropping any that are malformed.
func decodeAlternates(_ written: [String]) -> [[Syllable]] {
    written.compactMap(decodeReading)
}

/// An entry's 國語 column: its delta, then any alternates after a comma.
func decodeTaiwan(_ text: String) -> (tw: [Syllable]?, twAlternates: [[Syllable]]?) {
    let parts = text.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
    let tw = decodeReading(parts.first ?? "")
    let alternates = decodeAlternates(Array(parts.dropFirst()))
    return (tw, alternates.isEmpty ? nil : alternates)
}

/// The name boundaries a flags column states, empty where it states none.
///
/// The column is `p` followed by dot-separated decimal positions, such as
/// `p2.4`, and anything else states none.
func nameBoundariesIn(_ flags: String) -> [Int] {
    guard flags.hasPrefix("p") else {
        return []
    }
    let rest = flags.dropFirst()
    let parts = rest.split(separator: ".", omittingEmptySubsequences: false)
    guard !parts.isEmpty,
        parts.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { $0 >= 0x30 && $0 <= 0x39 } })
    else {
        return []
    }
    return parts.map { Int($0)! }
}
