// The port of pinyinjs's src/decode/hints.ts.

/// A reading the caller asserts for a word or for one character.
///
/// No rule settles every polyphone, so an application that knows its own
/// content can say what the decode could only guess at:
///
/// ```swift
/// let options = ConvertOptions(readings: [try ReadingHint(word: "太长", reading: "tài cháng")])
/// ```
///
/// A word hint displaces whatever covered exactly the characters it names, so
/// it applies only where the decode reads that whole word. A positional hint
/// names one character by its offset in Unicode scalars from the start of the
/// text, and applies wherever that character is read.
///
/// pinyinjs takes these as `{ word, reading }` and `{ at, reading }` objects,
/// or as a record of words to readings.
public struct ReadingHint: Hashable, Sendable {
    /// What a hint names.
    public enum Target: Hashable, Sendable {
        /// A whole word.
        case word(String)
        /// One character, by its offset in Unicode scalars.
        case position(Int)
    }

    public let target: Target
    /// The asserted reading. A syllable written without a tone is neutral.
    public let reading: [Syllable]

    /// Assert the reading of a word.
    ///
    /// The reading is pinyin with tone marks or tone numbers, one syllable per
    /// space-separated token, such as `"yin2 xing2"`.
    public init(word: String, reading: String) throws {
        if word.isEmpty {
            throw ReadingHintError.noWord
        }
        target = .word(word)
        self.reading = try readHintReading(reading, word)
    }

    /// Assert the reading of the character at an offset, counted in Unicode
    /// scalars from the start of the text.
    public init(at position: Int, reading: String) throws {
        if position < 0 {
            throw ReadingHintError.notAPosition(position)
        }
        let subject = "position \(position)"
        let syllables = try readHintReading(reading, subject)
        if syllables.count != 1 {
            throw ReadingHintError.notOneSyllable(subject: subject, reading: reading)
        }
        target = .position(position)
        self.reading = syllables
    }
}

/// A reading hint that cannot be read.
public enum ReadingHintError: Error, Hashable, Sendable, CustomStringConvertible {
    case noWord
    case notAPosition(Int)
    case empty(subject: String)
    case notPinyin(subject: String, token: String)
    case notOneSyllable(subject: String, reading: String)

    public var description: String {
        switch self {
        case .noWord:
            "reading hint has no word"
        case .notAPosition(let at):
            "reading hint position is not an index: \(at)"
        case .empty(let subject):
            "reading hint for \(subject) is empty"
        case .notPinyin(let subject, let token):
            "reading hint for \(subject) is not pinyin: \(token)"
        case .notOneSyllable(let subject, let reading):
            "reading hint for \(subject) is not one syllable: \(reading)"
        }
    }
}

/// Read a hint's pinyin, taking a syllable with no tone as neutral.
func readHintReading(_ reading: String, _ subject: String) throws -> [Syllable] {
    let tokens = reading.unicodeScalars
        .split(whereSeparator: \.isJavaScriptWhitespace)
        .map { String(String.UnicodeScalarView($0)) }
    if tokens.isEmpty {
        throw ReadingHintError.empty(subject: subject)
    }
    return try tokens.map { token in
        guard var syllable = readSyllable(token) else {
            throw ReadingHintError.notPinyin(subject: subject, token: token)
        }
        syllable.tone = syllable.tone ?? .neutral
        return syllable
    }
}

/// A word hint, ready to match against a run's characters.
struct WordHint: Sendable {
    let characters: [String]
    let reading: [Syllable]
}

/// Hints sorted for the lattice: word hints longest first, and positional
/// hints by offset.
struct ResolvedHints: Sendable {
    let words: [WordHint]
    let at: OrderedMap<Int, Syllable>
}

/// Sort hints for the lattice.
func resolveHints(_ hints: [ReadingHint]) -> ResolvedHints {
    var words: [WordHint] = []
    var at = OrderedMap<Int, Syllable>()
    for hint in hints {
        switch hint.target {
        case .position(let position):
            at[position] = hint.reading[0]
        case .word(let word):
            words.append(WordHint(characters: toCharacters(word), reading: hint.reading))
        }
    }
    words = words.stableSorted { $0.characters.count > $1.characters.count }
    return ResolvedHints(words: words, at: at)
}
