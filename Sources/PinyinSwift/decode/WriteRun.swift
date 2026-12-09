// The port of pinyinjs's src/decode/write-run.ts.

/// Write a decoded Han run as pieces, with its locale's readings and sandhi.
func writeRun(
    _ dictionary: PinyinDictionary,
    _ words: [ScoredWord],
    _ locale: ChineseLocale,
    _ written: Written,
    _ sandhi: SandhiOptions
) -> [ConvertedPiece] {
    let read = words.map { readingFor(dictionary, $0.word, locale) }
    let readings =
        !sandhi.yiBu
        ? read
        : neutraliseBu(dictionary, words.map(\.word), read, locale)
    let flattened = applySandhi(
        readings.flatMap { $0 },
        sandhi,
        groupingOf(dictionary, words, readings, sandhi.thirdTone),
        charactersPerSyllable(words, readings)
    )

    var at = 0
    var pieces: [ConvertedPiece] = []
    for (index, scored) in words.enumerated() {
        let length = readings[js: index]?.count ?? 0
        if index > 0 {
            pieces.append(plainPiece(scored.word.separator?.rawValue ?? " "))
        }
        pieces += writeWord(
            flattened.jsSlice(at, at + length),
            scored.confidence.count == length ? scored.confidence : [],
            scored.word,
            written
        )
        at += length
    }
    return pieces
}

/// Rewrite the text of a conversion's pieces with a pass over all of them.
func rewrite(_ pieces: [ConvertedPiece], _ pass: ([String]) -> [String]) -> [ConvertedPiece] {
    let rewritten = pass(pieces.map(\.text))
    return pieces.enumerated().map { at, piece in
        let text = rewritten[js: at] ?? piece.text
        return text.isIdentical(to: piece.text) ? piece : piece.with(text: text)
    }
}
