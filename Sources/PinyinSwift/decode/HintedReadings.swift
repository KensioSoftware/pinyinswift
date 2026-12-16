// The port of pinyinjs's src/decode/hinted-readings.ts.

/// A run's readings with the tone taken off each 不 and 方位词 the options
/// name, except at a position in `hinted`. The options' locale decides
/// whether any tone comes off.
func tonelessReadings(
    _ dictionary: PinyinDictionary,
    _ words: [DecodedWord],
    _ read: [[Syllable]],
    _ options: ConvertOptions,
    _ hinted: Set<Int>
) -> [[Syllable]] {
    let locale = options.locale
    return keepHinted(
        words,
        read,
        neutraliseLocalisers(
            words,
            neutraliseBu(dictionary, words, read, locale, options.tonelessBu),
            locale,
            options.tonelessLocalisers
        ),
        hinted
    )
}

/// A run's readings with the syllables a caller asserted put back.
///
/// The toneless passes read the words around a 不 or a 里 and know nothing of
/// hints. `rewritten` is what they made of `read`, one reading per word, and
/// `hinted` holds the asserted positions, counted in characters from the
/// start of the run. A syllable at one of them is taken from `read`. A word
/// whose reading does not line up with its characters has no positions to
/// match and is left as rewritten.
private func keepHinted(
    _ words: [DecodedWord],
    _ read: [[Syllable]],
    _ rewritten: [[Syllable]],
    _ hinted: Set<Int>
) -> [[Syllable]] {
    if hinted.isEmpty {
        return rewritten
    }
    var at = 0
    return rewritten.enumerated().map { index, reading in
        let start = at
        let length = toCharacters(words[js: index]?.text ?? "").count
        at += length
        let original = read[js: index] ?? reading
        guard length == reading.count && length == original.count else {
            return reading
        }
        return reading.enumerated().map { within, syllable in
            hinted.contains(start + within) ? (original[js: within] ?? syllable) : syllable
        }
    }
}
