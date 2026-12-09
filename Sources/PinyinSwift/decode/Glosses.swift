// The port of pinyinjs's src/decode/glosses.ts.

private let opening: Set<String> = ["(", "（"]
private let closing: Set<String> = [")", "）"]

/// The run a bracketed gloss leads on to, where a Han run at a position is
/// followed by one: 贾(假)门.
func runAfterGloss(_ runs: [TextRun], _ at: Int) -> Int? {
    let isGlossed =
        runs[js: at]?.isHan == true
        && opening.contains(runs[js: at + 1]?.text ?? "")
        && runs[js: at + 2]?.isHan == true
        && closing.contains(runs[js: at + 3]?.text ?? "")
        && runs[js: at + 4]?.isHan == true
    return isGlossed ? at + 4 : nil
}

/// The words of the runs a run reads on from and into across a gloss.
func glossContext(_ runs: [TextRun], _ words: [[DecodedWord]], _ at: Int) -> GroupingContext {
    let before = runAfterGloss(runs, at - 4) == at ? words[js: at - 4] : nil
    let after = runAfterGloss(runs, at)
    return GroupingContext(
        before: unflagged(before ?? []),
        after: unflagged(after.flatMap { words[js: $0] } ?? []),
        hinted: nil
    )
}

private func unflagged(_ words: [DecodedWord]) -> [DecodedWord] {
    words.map { word in
        guard characterCount(word.text) == 1 else {
            return word
        }
        var plain = word
        plain.isProperNoun = false
        plain.partOfSpeech = ""
        return plain
    }
}
