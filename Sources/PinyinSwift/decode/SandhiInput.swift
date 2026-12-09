// The port of pinyinjs's src/decode/sandhi-input.ts.
//
// What the sandhi pass needs from a decoded run beyond the syllables: where
// the words and their parts are, and which 汉字 each syllable reads.

/// Where the words and their constituents fall.
///
/// One entry per word always, because 一 sandhi reads the word ends. Where a
/// word divides is only worked out for third-tone sandhi, the only pass that
/// reads it.
func groupingOf(
    _ dictionary: PinyinDictionary,
    _ words: [ScoredWord],
    _ readings: [[Syllable]],
    _ isThirdTone: Bool
) -> SandhiGrouping {
    words.enumerated().map { index, scored in
        let reading = readings[js: index] ?? []
        if !isThirdTone {
            return .word(reading.count)
        }
        if let division = divisionOf(dictionary, scored.word.text, reading) {
            return .parts([division.0, division.1])
        }
        return .word(reading.count)
    }
}

/// One 汉字 per syllable, where a word offers one.
///
/// A word whose reading is a different length from its text (玩儿 as `wánr`)
/// gives its syllables none, and the pass falls back to their spellings.
func charactersPerSyllable(_ words: [ScoredWord], _ readings: [[Syllable]]) -> [String?] {
    words.enumerated().flatMap { index, scored -> [String?] in
        let reading = readings[js: index] ?? []
        let held = toCharacters(scored.word.text)
        return held.count == reading.count
            ? held.map { Optional($0) }
            : [String?](repeating: nil, count: reading.count)
    }
}
