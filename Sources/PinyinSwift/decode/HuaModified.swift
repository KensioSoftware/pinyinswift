// The port of pinyinjs's src/decode/hua-modified.ts.

// What the modifier before a 的 says about the 话 after it: 他刻薄的话,
// 说了很蠢的话, 用通俗的话解释.

/// Whether the 的 follows an adjective of speech that somebody said.
///
/// The adjective can carry a degree (很蠢, 这么卑鄙), and before it stands a
/// speaker (他刻薄的话), a verb of speaking (说了很蠢的话) or another 的
/// (我说过的最愚蠢的话). A bare 难听的话 is left to the conditional.
func describesSpeech(_ context: EdgeContext, _ from: Int) -> Bool {
    guard let quality = wordsEndingAt(context, from, 2).first(where: { ofSpeech.contains($0) })
    else {
        return false
    }
    var start = from - toCharacters(quality).count
    if let degree = wordsEndingAt(context, start, 2).first(where: { huaDegree.contains($0) }) {
        start -= toCharacters(degree).count
    }
    if at(context, start - 1) == "的"
        || wordsEndingAt(context, start, 2).contains(where: { persons.contains($0) })
    {
        return true
    }
    var verb = start - 1
    while verb > start - 4 && speakingTail.contains(at(context, verb)) {
        verb -= 1
    }
    return speaking.contains(at(context, verb))
}

/// Whether the 话 is the words something is put in: 用通俗的话解释.
///
/// A 用 in the few characters before the 的, standing as a word of its own, and
/// a verb of explaining at the 话's end or one character on. 用电脑的话就快多了
/// has no such verb, and 有用的话 has its 用 inside another word.
func explainsIn(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    var uses = false
    var index = from - 1
    while index >= max(0, from - 5) {
        defer { index -= 1 }
        let character = at(context, index)
        if character == "的" {
            return false
        }
        if character == "用" && wordEndingAt(context, index + 1, 2) == "用" {
            uses = true
            break
        }
    }
    return uses
        && [to, to + 1].contains { index in
            guard let word = wordStartingAt(context, index) else {
                return false
            }
            return explaining.contains(word)
        }
}
