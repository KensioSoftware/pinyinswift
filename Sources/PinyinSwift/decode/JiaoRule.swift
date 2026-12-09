// The port of pinyinjs's src/decode/jiao-rule.ts.

// Whether a 教 is teaching or is the noun 教. Teaching takes an object or is
// followed by aspect, and only a verb takes either, so the tags around it are
// the evidence.

/// Whether a syllable is `jiāo`, the verbal reading of 教.
func isJiao(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .j && syllable?.final == .iao && syllable?.tone == .first
}

/// What a 教 that is teaching governs: the thing or the person taught.
///
/// A pronoun, a common noun, a name or one of the tags jieba gives a subject:
/// 教我, 教英语, 教孩子, 教玛丽. `ns` is absent, since the only 教 with a place
/// tag after it over the corpus is 教青局, an office.
let taughtTags: Set<String> = ["r", "n", "nz", "nr", "nt", "ng"]

/// What a 教 that is teaching a skill governs: the verb for the skill.
///
/// 教游泳, 教阅读, 教唱歌. A single character is not enough: the 育, 练 and 会
/// after a bare 教 are the second halves of 教育, 教练 and 教会.
private let skillTags: Set<String> = ["v", "vn"]

/// Whether a word names something a 教 can teach: a person, a thing or a skill.
private func isTaught(_ context: EdgeContext, _ word: String) -> Bool {
    let tag = tagOf(context, word)
    return taughtTags.contains(tag) || (skillTags.contains(tag) && toCharacters(word).count > 1)
}

/// The particle that turns what is before it into an adverb of the verb after:
/// 她兢兢业业地教了多年书.
private let adverbial = "地"

/// The words that can only be governing a verb, whatever comes after them.
///
/// The far side of the context, for the 教 that teaches nothing named:
/// 他怎么教，我都学不会, 你没能力教, 这在学校是不教的. Written out because jieba
/// calls 会 `v` and 怎么 `r`, so no tag names this set.
private let governing: Set<String> = [
    "不",
    "能",
    "会",
    "會",
    "要",
    "想",
    "该",
    "該",
    "也",
    "别",
    "別",
    "没",
    "沒",
    "怎么",
    "怎麼",
    "怎样",
    "怎樣",
]

/// Whether the 教 at a position is teaching something to somebody.
///
/// A 教 with a pronoun, a noun or a name after it is governing it, and a 教 with
/// 了, 过, 着 or 得 after it is a verb whatever follows that. A particle in front
/// of it rules it out, since a verb does not follow one. ``governing`` is the
/// case where nothing follows to look at.
func isTeachingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let before = wordEndingAt(context, at)
    if before != adverbial && tagOf(context, before).jsHasPrefix(particleTag) {
        return false
    }
    return governing.contains(before ?? "")
        || aspect.contains(context.characters[js: at + 1] ?? "")
        || wordsStartingAt(context, at + 1).contains { word in isTaught(context, word) }
}

/// 教 read as `jiāo` where it is teaching rather than a religion.
///
/// The dictionary stores 教 as `jiào` with `jiāo` as an alternate, and `jiào`
/// is right for the compounds (教育, 宗教), which reach their reading through
/// the word. The 教 that stands as a word of its own is the verb: 他在北京大学
/// 教了三年书 came out `jiàole`.
///
/// Forcing the single-character edge is not enough on its own, because a
/// reading spanning two characters carries its own 教 into the position
/// (王老师教 read `jiào` off 师教). Those are untagged pairs, so an untagged
/// word ending in 教 that reads it otherwise is forbidden, and a tagged one
/// (任教, 宗教, 请教) is left alone.
let teachingJiao = EdgeRule(name: "teaching-jiao") { context in
    let edge = context.edge
    if edge.text == "教" {
        return isJiao(edge.reading[js: 0]) && isTeachingAt(context, edge.from)
            ? .force
            : .keep
    }
    return edge.partOfSpeech == ""
        && edge.text.jsHasSuffix("教")
        && edge.reading.count == edge.to - edge.from
        && !isJiao(edge.reading.jsAt(-1))
        && isTeachingAt(context, edge.to - 1)
        ? .forbid
        : .keep
}
