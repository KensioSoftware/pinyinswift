// The port of pinyinjs's src/transcription/bopomofo-symbols.ts.

/// How bopomofo writes a syllable.
public struct BopomofoOptions: Hashable, Sendable {
    /// How the first tone is written. Defaults to ``BopomofoFirstTone/plain``.
    public var firstTone: BopomofoFirstTone

    public init(firstTone: BopomofoFirstTone = .plain) {
        self.firstTone = firstTone
    }
}

/// How bopomofo writes the first tone.
///
/// Standard bopomofo leaves it unmarked. A syllable whose tone was never
/// written then comes back as a first tone, since bopomofo cannot say "no tone
/// at all". `mark` writes ˉ and keeps the two apart.
public enum BopomofoFirstTone: String, CaseIterable, Hashable, Sendable {
    case mark
    case plain = "none"
}

/// Write a syllable in bopomofo: 就 jiù becomes ㄐㄧㄡˋ.
///
/// Every initial and every final has a symbol, so anything the syllable parser
/// accepts can be written.
public func writeBopomofo(
    _ syllable: Syllable,
    options: BopomofoOptions = BopomofoOptions()
) -> String {
    let (medial, rhyme) = bopomofoPartsOf(syllable.final)
    let isEmptyRhyme = syllable.final == .i && emptyRhymeInitials.contains(syllable.initial)

    let written = [
        bopomofoInitialSymbols[syllable.initial] ?? "",
        isEmptyRhyme ? "" : (bopomofoMedialSymbols[medial] ?? ""),
        isEmptyRhyme ? "" : (bopomofoRhymeSymbols[rhyme] ?? ""),
    ]
    .joined()
    let suffix = syllable.erhua ? bopomofoErhuaSymbol : ""

    let tone = syllable.tone
    let mark = tone.flatMap { bopomofoToneMarks[$0] }
    guard let mark, !(tone == .first && options.firstTone != .mark) else {
        return "\(written)\(suffix)"
    }
    return tone == .neutral ? "\(mark)\(written)\(suffix)" : "\(written)\(mark)\(suffix)"
}

/// Write a word in bopomofo, its syllables separated by spaces as 教育部's
/// dictionaries write them.
public func writeBopomofoWord(
    _ syllables: [Syllable],
    options: BopomofoOptions = BopomofoOptions()
) -> String {
    syllables.map { writeBopomofo($0, options: options) }.joined(separator: " ")
}
