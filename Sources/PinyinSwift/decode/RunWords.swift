// The port of pinyinjs's src/decode/run-words.ts.

/// A run's decoded words, grouped into written words where asked.
func wordsOf(
    _ decoded: [ScoredWord],
    _ dictionary: PinyinDictionary,
    _ isGrouped: Bool,
    _ context: GroupingContext? = nil
) -> [ScoredWord] {
    guard isGrouped else {
        return decoded
    }
    return regroup(
        decoded,
        applyGrouping(decoded.map(\.word), dictionary, groupingRules, context)
    )
}

/// Carry each syllable's confidence over to the grouped words.
private func regroup(_ decoded: [ScoredWord], _ grouped: [DecodedWord]) -> [ScoredWord] {
    let confidence = decoded.flatMap(\.confidence)
    var at = 0
    return grouped.map { word in
        let held = confidence.jsSlice(at, at + word.reading.count)
        at += word.reading.count
        return ScoredWord(word: word, confidence: held)
    }
}

/// The positions in a run whose reading a hint asserts.
func hintedIn(_ within: ResolvedHints?, _ run: TextRun?) -> Set<Int> {
    guard let within, let run else {
        return []
    }
    return hintedPositions(within, toCharacters(run.text))
}

private func hintedPositions(_ hints: ResolvedHints, _ characters: [String]) -> Set<Int> {
    var hinted = Set(hints.at.keys)
    for hint in hints.words {
        for at in 0..<characters.count where matchesAt(hint, characters, at) {
            for index in 0..<hint.characters.count {
                hinted.insert(at + index)
            }
        }
    }
    return hinted
}
