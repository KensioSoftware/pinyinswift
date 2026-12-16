// The port of pinyinjs's src/decode/word.ts and the types of confidence.ts.

/// One word of a decoded run.
struct DecodedWord: Hashable, Sendable {
    var text: String
    var reading: [Syllable]
    var isProperNoun: Bool
    var partOfSpeech: String
    var isKnown: Bool
    /// What is written between this word's syllables when it is not written
    /// solid, or `nil` for solid.
    var separator: WordSeparator?

    init(
        text: String,
        reading: [Syllable],
        isProperNoun: Bool,
        partOfSpeech: String,
        isKnown: Bool,
        separator: WordSeparator? = nil
    ) {
        self.text = text
        self.reading = reading
        self.isProperNoun = isProperNoun
        self.partOfSpeech = partOfSpeech
        self.isKnown = isKnown
        self.separator = separator
    }
}

/// What may join a word's syllables in place of nothing. pinyinjs's only
/// value is `"-"`.
enum WordSeparator: String, Hashable, Sendable {
    case hyphen = "-"
}

/// A decoded word with the confidence of each of its syllables.
struct ScoredWord: Sendable {
    var word: DecodedWord
    /// One per syllable. An entry is nil for a syllable a grouping rule read
    /// again, since the decode's choice was about the reading it replaced.
    var confidence: [ReadingConfidence?]
}

/// A reading the decode considered for a stretch and rejected.
public struct ReadingAlternative: Hashable, Sendable {
    public let from: Int
    public let to: Int
    public let reading: [Syllable]
    public let cost: Double
}

/// How settled one syllable's reading was.
public struct ReadingConfidence: Hashable, Sendable {
    /// Whether every candidate reading of the stretch agreed.
    public let isLocked: Bool
    /// The rejected readings, cheapest first.
    public let alternatives: [ReadingAlternative]
}
