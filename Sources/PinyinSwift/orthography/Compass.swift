// The port of pinyinjs's src/orthography/compass.ts: the compass 东西 written
// as the one word it is.

/// 东, in both scripts.
private let dong: Set<String> = ["东", "東"]

/// 西, which both scripts write the same.
private let xi = "西"

/// Whether two words are 东 and 西 read `dōng xī`.
private func isCompass(_ head: DecodedWord, _ word: DecodedWord) -> Bool {
    guard let syllable = word.reading.first else {
        return false
    }
    return dong.contains(head.text)
        && word.text == xi
        && head.separator == nil
        && syllable.tone != .neutral
}

/// 东西走向 is `dōngxī zǒuxiàng`: east-west is one word.
///
/// The decode takes 东西 apart where it names the directions, so that 西 keeps
/// its tone (see decode/DongxiRule.swift), and that leaves two words, the
/// first of them flagged as a place. Joined, they are written as one word with
/// no capital, the way the dictionary writes 南北 `nánběi`.
let compassPair = GroupingRule(
    name: "compass-pair",
    apply: { words, _, _ in
        var grouped: [DecodedWord] = []
        for word in words {
            if let head = grouped.last, isCompass(head, word) {
                var joined = join(head, word)
                joined.isProperNoun = false
                grouped[grouped.count - 1] = joined
                continue
            }
            grouped.append(word)
        }
        return grouped
    }
)
