// The port of pinyinjs's src/grade/typed-reading.ts.

/// One syllable of what was typed.
struct TypedSyllable: Sendable {
    let text: String
    let syllable: Syllable?
    /// The toneless spelling this is aligned and compared by.
    let base: String
    /// The tone written on it, or `nil` where none was.
    let tone: Tone?
    /// Whether a written word begins here.
    let startsWord: Bool
}

/// Read what was typed, one syllable at a time.
///
/// Word spacing is kept only as where words start, and the apostrophes and
/// hyphens inside a word are read as syllable boundaries. A stretch that is
/// not pinyin comes back whole.
func typedReading(_ typed: String) -> [TypedSyllable] {
    let tokenised = tokenisePinyin(typed)
    return tokenised.syllables.enumerated().map { at, text in
        let syllable = readSyllable(text)
        return TypedSyllable(
            text: text,
            syllable: syllable,
            base: syllable.map(writeSyllableSpelling) ?? text.lowercased().nfc,
            tone: syllable?.tone,
            startsWord: tokenised.wordStarts.contains(at)
        )
    }
}
