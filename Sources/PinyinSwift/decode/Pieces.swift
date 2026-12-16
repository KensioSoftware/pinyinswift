// The port of pinyinjs's src/decode/pieces.ts and the piece types of
// convert-options.ts.

/// One piece of a conversion: a syllable, or the text between two of them.
struct ConvertedPiece: Sendable {
    let text: String
    /// The syllable this piece writes, or `nil` where it writes none.
    let syllable: Syllable?
    /// The characters this piece reads, where it names any of its own.
    let source: String?
    /// How settled the syllable was, where the decode reported it.
    let confidence: ReadingConfidence?

    /// A copy with other text, as `{ ...piece, text }` makes one.
    func with(text: String) -> ConvertedPiece {
        ConvertedPiece(text: text, syllable: syllable, source: source, confidence: confidence)
    }

    /// A copy with another source, as `{ ...piece, source }` makes one.
    func with(source: String?) -> ConvertedPiece {
        ConvertedPiece(text: text, syllable: syllable, source: source, confidence: confidence)
    }
}

/// The orthographic choices a conversion has settled.
struct Written: Sendable {
    let notation: ToneNotation
    let apostrophe: ApostropheStyle
    let capitals: CapitalStyle
}

/// The reading a word takes in a locale.
func readingFor(
    _ dictionary: PinyinDictionary,
    _ word: DecodedWord,
    _ locale: ChineseLocale
) -> [Syllable] {
    if locale != .zhTW {
        return word.reading
    }
    let entry = dictionary.lookup(word.text)
    guard let entry, let taiwanReading = entry.taiwanReading else {
        return taiwanReadingOf(dictionary, word) ?? word.reading
    }
    return isSameReading(entry.reading, word.reading) ? taiwanReading : word.reading
}

/// A piece that writes no reading and names no characters.
func plainPiece(_ text: String) -> ConvertedPiece {
    ConvertedPiece(text: text, syllable: nil, source: nil, confidence: nil)
}

/// A piece that writes its source text as it is.
func sourcePiece(_ text: String) -> ConvertedPiece {
    ConvertedPiece(text: text, syllable: nil, source: text, confidence: nil)
}

/// The characters each syllable of a reading reads.
func sourcesOf(_ word: String, _ reading: [Syllable]) -> [String?] {
    let characters = toCharacters(word)
    if characters.count == reading.count {
        return characters
    }
    if characters.count < reading.count || !isErFinal(word) {
        return reading.indices.map { $0 == 0 ? word : nil }
    }
    var sources: [String] = []
    var deficit = characters.count - reading.count
    for character in characters {
        if deficit > 0, let previous = sources.last, isErCharacter(character) {
            sources[sources.count - 1] = previous + character
            deficit -= 1
            continue
        }
        sources.append(character)
    }
    return sources.count == reading.count ? sources : reading.indices.map { $0 == 0 ? word : nil }
}

/// Write one word's syllables as pieces.
func writeWord(
    _ reading: [Syllable],
    _ confidence: [ReadingConfidence?],
    _ word: DecodedWord,
    _ written: Written
) -> [ConvertedPiece] {
    if reading.isEmpty {
        return [sourcePiece(word.text)]
    }
    let isNumbered = written.notation == .numbers || written.notation == .superscript
    let spellings = markWord(
        reading.map { writeSyllable($0, notation: written.notation) },
        isNumbered ? .never : written.apostrophe
    )
    let isCapitalised = word.isProperNoun && written.capitals != .none
    let sources = sourcesOf(word.text, reading)
    return spellings.enumerated().map { at, spelling in
        ConvertedPiece(
            text: at == 0 && isCapitalised ? capitaliseWord(spelling) : spelling,
            syllable: reading[js: at],
            source: sources[js: at] ?? nil,
            confidence: confidence[js: at] ?? nil
        )
    }
}
