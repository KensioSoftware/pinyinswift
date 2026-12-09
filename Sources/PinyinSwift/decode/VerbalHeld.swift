// The port of pinyinjs's src/decode/verbal-held.ts.

/// The tagged words of more than one character starting at a position.
private func taggedWordsAt(_ context: EdgeContext, _ from: Int) -> [String] {
    wordsStartingAt(context, from).filter {
        toCharacters($0).count > 1 && tagOf(context, $0) != ""
    }
}

/// Whether a commoner tagged word crosses a word, taking its first or its
/// last character into a word of its own.
///
/// 冷气调高 holds 气调 as well as 冷气, and the decode takes 冷气 every time.
/// A word crossed like that is no claim on the characters it covers.
private func isCrossed(_ context: EdgeContext, _ from: Int, _ word: String) -> Bool {
    let to = from + toCharacters(word).count
    let own = context.dictionary.frequencyOf(word) ?? 0
    var start = max(0, from - 3)
    while start < to {
        defer { start += 1 }
        for rival in taggedWordsAt(context, start) {
            let end = start + toCharacters(rival).count
            let left = start < from && end > from && end < to
            let right = start > from && end > to
            let commoner = (context.dictionary.frequencyOf(rival) ?? 0) > own
            if (left || right) && commoner {
                return true
            }
        }
    }
    return false
}

/// Whether a tagged word of more than one character holds the position and
/// reads it some other way.
///
/// A frame is about a character standing as a word of its own: 词汇量 and 数量
/// decide their own 量. A word another word crosses is left out.
func isHeldAgainst(_ context: EdgeContext, _ at: Int, _ reading: Syllable) -> Bool {
    var from = max(0, at - 3)
    while from <= at {
        defer { from += 1 }
        for word in taggedWordsAt(context, from) {
            if from + toCharacters(word).count <= at || isCrossed(context, from, word) {
                continue
            }
            if let held = context.dictionary.lookup(word)?.reading[js: at - from],
                !isSameSyllable(held, reading)
            {
                return true
            }
        }
    }
    return false
}
