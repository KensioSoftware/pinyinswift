// The port of pinyinjs's src/transcription/yale.ts.

/// How a final is spelled after a given initial.
private func finalSpelling(_ initial: Initial, _ final: Final) -> String {
    if initial == .zero {
        return yaleZeroInitialSpellings[final] ?? yaleFinalSpelling(final)
    }
    if final == .i, yaleEmptyRhymeLetters[initial] != nil {
        return yaleEmptyRhymeLetters[initial] ?? ""
    }
    if final == .o, yaleLabialInitials.contains(initial) {
        return "wo"
    }
    return yaleFinalSpelling(final)
}

/// Spell a syllable in Yale, without its tone or its 儿化 suffix.
///
/// Yale does not write a letter twice. sy + ya is `sya`, and dz + z is `dz`.
private func baseSpelling(_ syllable: Syllable) -> String {
    let written = finalSpelling(syllable.initial, syllable.final)
    let spelt = yaleInitialSpellings[syllable.initial] ?? ""
    return spelt.jsHasSuffix(written.utf16Slice(0, 1))
        ? spelt + written.utf16Slice(1)
        : spelt + written
}

/// Spell a syllable in Yale without its tone: 西 xī is `syi`.
public func writeYaleSpelling(_ syllable: Syllable) -> String {
    baseSpelling(syllable) + (syllable.erhua ? yaleErhuaSuffix : "")
}

/// How a Yale syllable writes its tone.
public enum YaleTones: String, CaseIterable, Hashable, Sendable {
    /// Diacritics, the system's own notation and the same four pinyin uses.
    case marks
    /// A digit on the line. The only notation that writes the neutral tone.
    case numbers
    /// No tone.
    case plain = "none"
}

/// How to write Yale.
public struct YaleOptions: Hashable, Sendable {
    /// How the tone is written. Defaults to ``YaleTones/marks``.
    public var tones: YaleTones

    public init(tones: YaleTones = .marks) {
        self.tones = tones
    }
}

/// Put the tone mark on, including on the syllables with no vowel to take it.
///
/// The seven empty-rhyme syllables (`jr`, `chr`, `shr`, `r`, `dz`, `tsz` and
/// `sz`) take the mark on their last letter.
private func markTone(_ spelling: String, _ tone: Tone) -> String {
    let marked = applyToneMark(spelling, tone)
    return marked.isIdentical(to: spelling) ? (spelling + toneDiacritic(tone)).nfc : marked
}

/// Write a syllable in Yale: 就 jiù becomes `jyòu`.
///
/// The mark goes on the base, never on the 儿化 suffix, so 花儿 huār is
/// `hwār`. An unwritten tone stays unwritten. The neutral tone is written
/// unmarked, and only ``YaleTones/numbers`` tells it apart.
public func writeYale(_ syllable: Syllable, options: YaleOptions = YaleOptions()) -> String {
    let base = baseSpelling(syllable)
    let suffix = syllable.erhua ? yaleErhuaSuffix : ""
    guard let tone = syllable.tone, options.tones != .plain else {
        return base + suffix
    }
    return options.tones == .numbers
        ? base + suffix + String(tone.rawValue)
        : markTone(base, tone) + suffix
}

/// Write a word in Yale, one syllable after another, solid: 中國 is
/// `Jūnggwó`.
public func writeYaleWord(_ syllables: [Syllable], options: YaleOptions = YaleOptions()) -> String {
    syllables.map { writeYale($0, options: options) }.joined()
}

/// Every syllable each Yale spelling stands for.
private let index = indexInventory(baseSpelling)

/// Take the tone off, however it was written: a trailing digit, or else the
/// diacritics. An unmarked syllable has no tone.
private func splitTone(_ text: String) -> (String, Tone?) {
    // /^(.*?)([0-5])$/u: the last code point is a digit from 0 to 5, and
    // nothing before it is a line terminator.
    let scalars = Array(normaliseSuperscript(text).unicodeScalars)
    if let last = scalars.last, ("0"..."5").contains(last),
        !scalars.dropLast().contains(where: isLineTerminator)
    {
        let rest = String(String.UnicodeScalarView(scalars.dropLast()))
        let digit = Int(last.value - 0x30)
        return (stripToneMarks(rest), Tone(notation: digit))
    }
    return (stripToneMarks(text), toneFromMarks(text))
}

/// Read a Yale syllable: `jyòu` becomes 就 jiù.
///
/// Returns every syllable the spelling stands for, which is one for all but a
/// handful, and none for anything that is not Yale.
public func readYale(_ text: String) -> [Syllable] {
    let (spelling, tone) = splitTone(text.jsTrimmed.nfc.lowercased())
    return readIndexed(index, spelling, tone, yaleErhuaSuffix)
}
