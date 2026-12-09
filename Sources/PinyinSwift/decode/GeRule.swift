// The port of pinyinjs's src/decode/ge-rule.ts.

// The 个人 whose 个 is counting one 人, and not the word *individual*.
//
// A bare 个 with no number stands for 一个 after a verb that introduces
// somebody, and the measure rule has nothing to go on there: 门口有个人,
// 想找个人聊聊天, 我今天雇了个人.

/// The word, in both scripts.
private let individual: Set<String> = ["个人", "個人"]

/// The verbs that bring an unnamed somebody into a sentence.
private let introducing: Set<String> = [
    "有",
    "找",
    "叫",
    "请",
    "請",
    "雇",
    "换",
    "換",
    "派",
]

/// The aspect particle that can sit between the verb and the 个.
private let perfective = "了"

/// The tag prefix jieba gives a noun.
private let nounTag = "n"

/// Whether a verb that introduces somebody stands in front of a 个人, with or
/// without a 了 after it.
///
/// 个人 in front of a noun is the modifier *personal* (我有个人问题), and only
/// a verb, a particle or the end of the run leaves the 人 to be the person.
private func isIntroduced(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    let characters = context.characters
    let verb = characters[js: from - 1] == perfective ? from - 2 : from - 1
    if !introducing.contains(characters[js: verb] ?? "") {
        return false
    }
    return !tagOf(context, wordStartingAt(context, to)).jsHasPrefix(nounTag)
}

/// 个人 is taken apart where an introducing verb makes its 个 count one 人.
///
/// The readings are `gè rén` either way, so this changes the segmentation and
/// the spacing.
let countedGe = EdgeRule(name: "counted-ge") { context in
    let edge = context.edge
    return individual.contains(edge.text) && isIntroduced(context, edge.from, edge.to)
        ? .forbid
        : .keep
}
