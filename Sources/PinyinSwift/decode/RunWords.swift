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
///
/// 分词连写 moves word boundaries, and a few rules also replace a reading:
/// 漂漂亮亮 takes the tones of 漂亮. The confidence describes the reading the
/// decode chose, and a replaced syllable reports none.
private func regroup(_ decoded: [ScoredWord], _ grouped: [DecodedWord]) -> [ScoredWord] {
    let confidence = decoded.flatMap(\.confidence)
    let chosen = decoded.flatMap(\.word.reading)
    var at = 0
    return grouped.map { word in
        let from = at
        at += word.reading.count
        let held: [ReadingConfidence?] = word.reading.enumerated().map { within, syllable in
            guard let decodedAs = chosen[js: from + within], isSameSyllable(syllable, decodedAs)
            else {
                return nil
            }
            return confidence[js: from + within] ?? nil
        }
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
