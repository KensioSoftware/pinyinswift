// The port of pinyinjs's src/grade/pair-syllables.ts.

/// Which expected syllable a typed one was matched with, where either has
/// one.
struct Pairing: Hashable, Sendable {
    let expected: Int?
    let actual: Int?
}

/// Match the expected syllables up with the typed ones.
///
/// Aligned on the toneless spellings, so one dropped syllable is one mistake
/// rather than a mistake on every syllable after it. What the alignment leaves
/// over is paired off within each gap, so 银行 typed `yínxíng` is one wrong
/// syllable rather than one missing and one extra.
func pairSyllables(_ expected: [String], _ actual: [String]) -> [Pairing] {
    var pairs: [Pairing] = []
    var held = 0
    var typed = 0

    func gap(_ untilExpected: Int, _ untilActual: Int) {
        while held < untilExpected || typed < untilActual {
            let takesExpected = held < untilExpected
            let takesActual = typed < untilActual
            pairs.append(
                Pairing(expected: takesExpected ? held : nil, actual: takesActual ? typed : nil))
            held += takesExpected ? 1 : 0
            typed += takesActual ? 1 : 0
        }
    }

    for anchor in alignSequences(expected, actual) {
        gap(anchor.expected, anchor.actual)
        pairs.append(Pairing(expected: held, actual: typed))
        held += 1
        typed += 1
    }
    gap(expected.count, actual.count)

    return pairs
}

/// What a typed syllable is, against what was expected in its place.
///
/// A syllable expected in the neutral tone and typed without a tone has had
/// its tone written correctly, since pinyin writes the neutral tone with no
/// mark.
func verdictFor(_ expected: ExpectedSyllable, _ actual: TypedSyllable) -> PinyinVerdict {
    guard let tones = expected.accepted[ExactString(actual.base)] else {
        return .wrong
    }
    guard let tone = actual.tone else {
        return tones.contains(.neutral) ? .correct : .toneless
    }
    return tones.contains(tone) ? .correct : .tone
}

/// Where a typed syllable falls against the word boundaries.
func spacingFor(_ expected: ExpectedSyllable, _ actual: TypedSyllable) -> SpacingVerdict {
    if actual.startsWord {
        return expected.acceptsBreak ? .correct : .split
    }
    return expected.acceptsJoin ? .correct : .joined
}
