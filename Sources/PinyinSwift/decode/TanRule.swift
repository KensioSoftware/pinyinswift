// The port of pinyinjs's src/decode/tan-rule.ts: whether a 弹 is plucked or is
// a bullet. The two readings are a verb and a noun, so what settles it is what
// the word beside it is doing.

/// Whether a syllable is `tán`, the verbal reading of 弹.
func isTan(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .t && syllable?.final == .an && syllable?.tone == .second
}

/// The character in both scripts, since 彈 is not the shape 弹 is.
let plucked: Set<String> = ["弹", "彈"]

/// Whether the character at a position is 弹, in either script.
func isPluckedAt(_ context: EdgeContext, _ at: Int) -> Bool {
    plucked.contains(context.characters[js: at] ?? "")
}

/// What a 弹 that is playing governs: the instrument, the piece or its
/// composer.
///
/// The name tags are in because jieba calls 吉他 `ns` and 管风琴 `nr`, and `m`
/// because a piece is as often counted as named.
let playedTags: Set<String> = ["n", "nz", "nr", "ns", "nt", "ng", "m"]

/// Whether a word is an object rather than the far half of a compound.
///
/// 弹 joins bound morphemes into nouns readily (着弹点, 掷弹兵, 弹洞), each with a
/// single tagged character after the 弹. What the verb governs is a word of
/// two characters or more: 吉他, 竖琴, 一曲.
private func isPlayedObject(_ word: String?) -> Bool {
    guard let word else {
        return false
    }
    return toCharacters(word).count > 1
}

/// Whether the 弹 at a position is playing something.
///
/// A 弹 with an instrument, a tune or a name after it is governing it, and a
/// 弹 with 了, 过, 着 or 得 after it is a verb whatever follows. A particle in
/// front of it rules it out.
private func isPlayingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    if tagOf(context, wordEndingAt(context, at)).jsHasPrefix(particleTag) {
        return false
    }
    if aspect.contains(context.characters[js: at + 1] ?? "") {
        return true
    }
    let played = wordStartingAt(context, at + 1)
    return isPlayedObject(played) && playedTags.contains(tagOf(context, played))
}

/// 弹 read as `tán` where it is playing rather than a projectile.
///
/// The character is stored `dàn` with `tán` as an alternate, which is right for
/// the compounds (子弹, 导弹) that carry their own reading, and wrong for the 弹
/// that stands as a word of its own, which in running text is the verb. See
/// ``isPlayingAt(_:_:)`` for what decides it. An untagged pair ending in a
/// playing 弹 and reading it otherwise is forbidden, since a reading spanning
/// two characters carries its own 弹 into the position (和弹 in
/// 我的爱好是开车和弹吉他).
let playingTan = EdgeRule(
    name: "playing-tan",
    verdictFor: { context in
        let edge = context.edge
        if plucked.contains(edge.text) {
            return isTan(edge.reading[js: 0]) && isPlayingAt(context, edge.from)
                ? .force
                : .keep
        }
        return edge.partOfSpeech == ""
            && isPluckedAt(context, edge.to - 1)
            && edge.reading.count == edge.to - edge.from
            && !isTan(edge.reading.jsAt(-1))
            && isPlayingAt(context, edge.to - 1)
            ? .forbid
            : .keep
    }
)
