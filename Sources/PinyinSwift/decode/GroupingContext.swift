// The port of pinyinjs's src/decode/grouping-context.ts: what a Han run's
// grouping rules are told about the runs around it.

/// What the grouping rules are told about the runs around a Han run.
///
/// The words across a bracketed gloss (see Glosses.swift), the positions a
/// caller asserted, and whether a sentence ends straight after the run.
private func groupingContext(
    _ runs: [TextRun],
    _ words: [[DecodedWord]],
    _ within: ResolvedHints?,
    _ at: Int
) -> GroupingContext {
    let gloss = glossContext(runs, words, at)
    return GroupingContext(
        before: gloss.before,
        after: gloss.after,
        hinted: hintedIn(within, runs[js: at]),
        endsSentence: endsSentenceAfter(runs, at)
    )
}

/// Whether the run after a Han run ends a sentence where it starts.
///
/// An ellipsis ends one only as the last run of the text.
private func endsSentenceAfter(_ runs: [TextRun], _ at: Int) -> Bool {
    startsBySentenceEnding(runs[js: at + 1]?.text ?? "", at + 2 >= runs.count)
}

/// Apply 分词连写 to every decoded run.
///
/// Grouped once every run is decoded, because a run either side of a bracketed
/// gloss reads on from the other: the 氏 after 门贾(假) makes its 贾 a surname.
func groupRuns(
    _ scored: [[ScoredWord]],
    _ runs: [TextRun],
    _ withinRuns: [ResolvedHints?],
    _ dictionary: PinyinDictionary,
    _ isGrouped: Bool
) -> [[ScoredWord]] {
    let ungrouped = scored.map { $0.map(\.word) }
    return scored.enumerated().map { at, words in
        wordsOf(
            words,
            dictionary,
            isGrouped,
            groupingContext(runs, ungrouped, withinRuns[js: at] ?? nil, at)
        )
    }
}
