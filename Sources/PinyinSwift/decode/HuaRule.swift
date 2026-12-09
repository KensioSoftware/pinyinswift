// The port of pinyinjs's src/decode/hua-rule.ts.

// The 话 after a structural 的, which is the noun *words* and not half of 的话.
//
// 的话 is a word, the clause-final *if* of 要是下雨的话. The same two characters
// are just as often the particle 的 and the noun 话 it modifies: 他说的话,
// 听妈妈的话.

/// A word with a leading negation taken off, as pinyinjs's
/// `word.replace(NEGATION, "")` does.
private func withoutNegation(_ word: String) -> String {
    guard let first = word.unicodeScalars.first, negation.contains(first) else {
        return word
    }
    return String(word.unicodeScalars.dropFirst())
}

/// Whether the 的 marks whose words they are, 他的话 and 听老师的话.
///
/// The owner is a person, and it either opens the run with something said
/// about the words after them (他的话让我吃惊) or is the object of a verb that
/// takes words (听妈妈的话, 相信你的话). A noun owner is a word of two
/// characters or more, since 热的话就脱衣服 is tagged as a noun and is the
/// conditional. A negated verb counts as the verb: 为什么不听我的话 finds 听 in
/// 不听.
private func isOwned(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    guard let owner = wordEndingAt(context, from, 3) else {
        return false
    }
    let isPerson = persons.contains(owner)
    if !isPerson
        && (toCharacters(owner).count < 2 || !ownerTags.contains(tagOf(context, owner)))
    {
        return false
    }
    var start = from - toCharacters(owner).count
    if start == 0 {
        return to < context.characters.count
    }
    let possessor = wordEndingAt(context, start, 2)
    if !isPerson, let possessor, persons.contains(possessor) {
        start -= toCharacters(possessor).count
    }
    var verb = start
    while verb > start - 2 && receivingTail.contains(at(context, verb - 1)) {
        verb -= 1
    }
    return wordsEndingAt(context, verb).contains { word in
        receiving.contains(word) || receiving.contains(withoutNegation(word))
    }
}

/// 的话 is taken off the lattice where the 话 is the noun its 的 modifies.
///
/// The conditional is the default, and the rule names the contexts where it
/// cannot be: a 吗 or 里 after the 话, a time the words were said, a verb of
/// speaking before the 的, a kind of words that verb is saying, a 句 counting
/// them, an adjective of speech, the words something is explained in, or a
/// person whose words they are. This changes the spacing and the segmentation
/// rather than any syllable: `shuō de huà`, not `shuō dehuà`.
let nounHua = EdgeRule(name: "noun-hua") { context in
    let edge = context.edge
    if !deHua.contains(edge.text) {
        return .keep
    }
    let from = edge.from
    let to = edge.to
    let before = wordEndingAt(context, from, 2)
    return afterNoun.contains(at(context, to))
        || (before != nil && earlier.contains(before!))
        || followsSpeaking(context, from)
        || saysKind(context, from)
        || isCounted(context, from)
        || describesSpeech(context, from)
        || explainsIn(context, from, to)
        || isOwned(context, from, to)
        ? .forbid
        : .keep
}
