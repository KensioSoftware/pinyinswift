// The port of pinyinjs's src/decode/write-run.ts.

/// Write a decoded Han run as pieces, with its locale's readings and sandhi.
///
/// `hinted` holds the positions in the run whose reading a caller asserted.
func writeRun(
    _ dictionary: PinyinDictionary,
    _ words: [ScoredWord],
    _ locale: ChineseLocale,
    _ written: Written,
    _ options: ConvertOptions = ConvertOptions(),
    _ hinted: Set<Int> = []
) -> [ConvertedPiece] {
    let sandhi = options.sandhi
    let read = words.map { readingFor(dictionary, $0.word, locale) }
    // 不 loses its tone in a potential complement, which only the words around
    // it can say, so it is settled before sandhi would read it as `bù`. A
    // syllable at a position in `hinted` keeps the tone the caller gave it.
    var toneless = options
    toneless.locale = locale
    let readings = tonelessReadings(dictionary, words.map(\.word), read, toneless, hinted)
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
