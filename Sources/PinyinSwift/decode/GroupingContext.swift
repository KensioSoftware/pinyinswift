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
        endsSentence: endsSentenceAfter(runs, at),
        endsClause: endsSentenceAfter(runs, at)
            || startsByClauseEnding(runs[js: at + 1]?.text ?? ""),
        markBefore: nearestMark(runs, at, -1, -1),
        markAfter: nearestMark(runs, at, 1, 0)
    )
}

/// The character of the nearest run that holds more than spaces.
///
/// The search walks out from the run at `from`, backwards for a `step` of -1
/// and forwards for 1. `end` is the character wanted from the run found: 0
/// for its first and -1 for its last.
private func nearestMark(_ runs: [TextRun], _ from: Int, _ step: Int, _ end: Int) -> String {
    var index = from + step
    while index >= 0 && index < runs.count {
        let text = runs[index].text.jsTrimmed
        if !text.isEmpty {
            let characters = toCharacters(text)
            return (end < 0 ? characters.jsAt(end) : characters[js: end]) ?? ""
        }
        index += step
    }
    return ""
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
