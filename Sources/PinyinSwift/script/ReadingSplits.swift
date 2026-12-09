// The port of pinyinjs's src/script/reading-splits.ts.

/// The glyph mappings whose Hong Kong form depends on how the character is
/// read, keyed by character and then by reading without tone.
///
/// 著 is Hong Kong's 着 except at `zhù`, so the split names 著 itself there. 參
/// is Hong Kong's 蔘 only at `shēn` (ginseng), so the split is the whole of its
/// mapping and 參 is absent from the flat Hong Kong table. 著's `zhuó` is left
/// out because CC-CEDICT writes it both ways.
private let readingSplits: [Unicode.Scalar: [(reading: String, form: String)]] = [
    "著": [(reading: "zhu", form: "著")],
    "參": [(reading: "shen", form: "蔘")],
]

/// A reading key ignoring tone and 儿化, which never bear on a glyph choice.
private func readingKey(_ syllable: Syllable?) -> String? {
    guard let syllable else {
        return nil
    }
    return syllable.initial.rawValue + syllable.final.rawValue
}

/// The form a split writes at a reading, or `nil` where none applies.
func splitFormAt(_ character: String, _ syllable: Syllable?) -> String? {
    guard let scalar = singleScalar(character), let splits = readingSplits[scalar] else {
        return nil
    }
    let key = readingKey(syllable) ?? ""
    return splits.first { $0.reading.isIdentical(to: key) }?.form
}

/// Every form a split writes for a character, in the order the table lists
/// them.
func splitFormsOf(_ character: String) -> [String] {
    guard let scalar = singleScalar(character) else {
        return []
    }
    return (readingSplits[scalar] ?? []).map(\.form)
}

/// Whether a character's regional form depends on how it is read.
///
/// A conversion with no reading for such a character reports its choice as a
/// guess.
public func isReadingSensitive(_ character: String) -> Bool {
    guard let scalar = singleScalar(character) else {
        return false
    }
    return readingSplits[scalar] != nil
}

/// Whether a character's Hong Kong form applies at one reading rather than
/// all of them: true where the split names a form other than the character.
func isReadingScoped(_ character: String) -> Bool {
    splitFormsOf(character).contains { !$0.isIdentical(to: character) }
}

/// The scalar of a one-scalar string, or `nil` for any other string.
func singleScalar(_ character: String) -> Unicode.Scalar? {
    var scalars = character.unicodeScalars.makeIterator()
    guard let first = scalars.next(), scalars.next() == nil else {
        return nil
    }
    return first
}
