// The port of pinyinjs's src/decode/guo-rule.ts.

// Whether a 过 is the experiential aspect marker or a verb of its own. The
// marker is toneless and the verb is `guò`, and the word in front is the
// evidence, since only a verb takes aspect.

/// The two characters the experiential marker is written with.
private let marker: Set<String> = ["过", "過"]

/// The tag prefix jieba gives a verb. A prefix, so that `vn`, `vd` and `vi`
/// are in.
private let verbTag = "v"

/// The negator jieba tags a verb, in both scripts. 考试没过 failed the exam,
/// and the 过 after 没 is still the verb.
private let negator: Set<String> = ["没", "沒"]

/// Common verbs jieba tags as something else, in both scripts.
///
/// jieba gives a word one tag. 问, 学, 结 and 经历 are tagged nouns, 用 a
/// preposition, and 踩 and 刷 the catch-all `zg`. The longest word ending in
/// front of the 过 is asked, so 学 does not answer for 大学.
private let mistaggedVerbs: Set<String> = Set(
    "问 問 学 學 用 结 結 踩 刷 经历 經歷".split(separator: " ").map(String.init))

/// Whether a syllable is toneless `guo`, the reading the marker takes.
private func isGuo(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .g && syllable?.final == .uo && syllable?.tone == .neutral
}

/// Whether a verb ends at a position.
///
/// Every word ending there is asked, not only the longest: 前去 is a time word
/// and hides the 去 inside it in 我以前去过这家店.
private func isVerbEndingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    if negator.contains(context.characters[js: at - 1] ?? "") {
        return false
    }
    return mistaggedVerbs.contains(wordEndingAt(context, at) ?? "")
        || wordsEndingAt(context, at).contains { word in
            tagOf(context, word).jsHasPrefix(verbTag)
        }
}

/// Whether a pair the dictionary holds carries a fourth-tone 过 into a
/// marker's position.
///
/// Forcing the single-character edge settles nothing on its own, since a
/// reading spanning two characters brings its own 过 with it (见过, 吃過飯).
/// Only a pair is asked, and only one holding a syllable for each character. A
/// three-character key is a word in its own right and keeps its 过.
private func carriesGuo(_ context: EdgeContext, _ edge: LatticeEdge) -> Bool {
    if edge.to - edge.from != 2 || edge.reading.count != 2 {
        return false
    }
    return toCharacters(edge.text).enumerated().contains { offset, character in
        marker.contains(character)
            && !isGuo(edge.reading[js: offset])
            && isVerbEndingAt(context, edge.from + offset)
    }
}

/// 过 read toneless where it marks experiential aspect.
///
/// 他去过法国 came out `qùguò`. The dictionary already holds the toneless
/// reading as an alternate of `guò`; what was missing is a preference. A 过
/// with a verbal word ending immediately before it is the marker (去过, 吃过,
/// 听说过). See ``carriesGuo`` for the untagged pairs that carry a `guò` past a
/// forced edge.
///
/// A 过 inside a 离合词 is the marker whatever the head is tagged. 理过三次发
/// parts 理发 around it, and jieba tags 理 a noun (see
/// ``headsSeparatedCompound(_:_:)``).
let experientialGuo = EdgeRule(name: "experiential-guo") { context in
    let edge = context.edge
    if marker.contains(edge.text) {
        return isGuo(edge.reading[js: 0])
            && (isVerbEndingAt(context, edge.from)
                || headsSeparatedCompound(context, edge.from - 1))
            ? .force
            : .keep
    }
    return edge.partOfSpeech == "" && carriesGuo(context, edge) ? .forbid : .keep
}
