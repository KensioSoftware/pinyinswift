// The port of pinyinjs's src/decode/convert-pipeline.ts.

/// Run the conversion pipeline over a text with a given decoder.
func convertWith(
    _ decode: Decode,
    _ dictionary: PinyinDictionary,
    _ text: String,
    _ options: ConvertOptions
) -> [ConvertedPiece] {
    let written = Written(
        notation: options.notation,
        apostrophe: options.apostrophe,
        capitals: options.capitals
    )
    let sandhi = options.sandhi
    var converted: [ConvertedPiece] = []

    let runs = splitRuns(text)
    // An empty list of hints decodes the same as none.
    let hints = options.readings.isEmpty ? nil : resolveHints(options.readings)
    // Where each run starts, in code points.
    var starts: [Int] = []
    var start = 0
    for run in runs {
        starts.append(start)
        start += characterCount(run.text)
    }
    // Numbers are read before anything is decoded, because a number needs to
    // know what follows it.
    let read: [[NumeralSegment]] = runs.enumerated().map { at, run in
        run.isHan || options.numbers == .keep
            ? []
            : readNumbersIn(run.text, surroundingCharacters(runs, at))
    }
    let withinRuns: [ResolvedHints?] = runs.enumerated().map { at, run in
        hints.map { hintsWithin($0, starts[at], characterCount(run.text)) }
    }
    let scored: [[ScoredWord]] = runs.enumerated().map { at, run in
        guard run.isHan else {
            return []
        }
        return decode(
            dictionary, run.text, contextAround(runs, read, at), withinRuns[at], options.locale)
    }
    // Grouped once every run is decoded, because a run either side of a
    // bracketed gloss reads on from the other.
    let ungrouped = scored.map { $0.map(\.word) }
    let decoded: [[ScoredWord]] = scored.enumerated().map { at, words in
        let gloss = glossContext(runs, ungrouped, at)
        return wordsOf(
            words,
            dictionary,
            options.grouping,
            GroupingContext(
                before: gloss.before,
                after: gloss.after,
                hinted: hintedIn(withinRuns[at], runs[js: at])
            )
        )
    }

    for (at, run) in runs.enumerated() {
        let words = decoded[js: at] ?? []
        if run.isHan {
            converted += writeRun(dictionary, words, options.locale, written, sandhi)
            continue
        }
        converted += writeNumbers(
            run.text,
            read[js: at] ?? [],
            surrounding(runs, decoded, at),
            written,
            sandhi
        )
    }
    var pieces = converted

    // Both of these read the whole conversion rather than one run.
    if options.capitals == .auto && isSentence(text) {
        pieces = rewrite(pieces, capitaliseSentenceParts)
    }
    return options.punctuation == .latin ? rewrite(pieces, toLatinPunctuationParts) : pieces
}
