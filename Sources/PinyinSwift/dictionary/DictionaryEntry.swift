// The port of pinyinjs's src/dictionary/dictionary-entry.ts.

/// What the dictionary knows about one word.
///
/// pinyinjs calls this `WordEntry`.
public struct WordEntry: Hashable, Sendable {
    /// The word, in the canonical glyph forms the key is written in.
    public let word: String
    /// The 普通话 reading.
    public let reading: [Syllable]
    /// The 國語 reading, or `nil` when it does not differ.
    public let taiwanReading: [Syllable]?
    /// Other 國語 readings, which hold for one sense of the word only, or
    /// `nil` when there are none.
    public let taiwanAlternates: [[Syllable]]?
    /// The part-of-speech tag jieba gives the word, or the empty string.
    public let partOfSpeech: String
    public let isProperNoun: Bool
    /// Where a proper name divides into its parts, in characters, or `nil`
    /// where CC-CEDICT does not divide it.
    public let nameBoundaries: [Int]?
    /// The decoding cost, where lower means more likely.
    public let cost: Double
}

/// Decode one line's columns into an entry.
///
/// `readingOf` is asked for a single character's stored reading, and is only
/// reached where the line's own reading column is empty.
func decodeEntry(
    _ word: String,
    _ columns: [String],
    _ readingOf: (String) -> String?,
    _ cost: Double
) -> WordEntry {
    let reading = columns[js: 0] ?? ""
    let taiwan = columns[js: 1] ?? ""
    let partOfSpeech = columns[js: 2] ?? ""
    let flags = columns[js: 3] ?? ""

    // An empty reading means the word is read as its characters' defaults.
    let encoded =
        reading.isEmpty
        ? toCharacters(word).map { readingOf($0) ?? "" }.joined(separator: " ")
        : reading
    let decoded = decodeReading(encoded) ?? []
    let (taiwanReading, taiwanAlternates) = decodeTaiwan(taiwan)
    let nameBoundaries = nameBoundariesIn(flags)

    return WordEntry(
        word: word,
        reading: decoded,
        taiwanReading: taiwanReading,
        taiwanAlternates: taiwanAlternates,
        partOfSpeech: partOfSpeech,
        isProperNoun: flags.contains(properNounFlag),
        nameBoundaries: nameBoundaries.isEmpty ? nil : nameBoundaries,
        cost: cost
    )
}
