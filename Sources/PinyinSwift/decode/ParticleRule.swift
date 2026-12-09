// The port of pinyinjs's src/decode/particle-rule.ts: the rules about words
// that begin at an aspect particle or at the adverbial 地.
//
// The full tier keeps keys no source tagged, many of them from the phrase
// corpus, and one that starts at a particle reads that particle as whatever it
// is at the head of a phrase.

/// Whether an edge is a word of more than one character that no source tagged
/// and that begins with one of the given characters.
private func isUntaggedFrom(_ context: EdgeContext, _ characters: Set<String>) -> Bool {
    let edge = context.edge
    return edge.to - edge.from >= 2
        && edge.partOfSpeech == ""
        && characters.contains(context.characters[js: edge.from] ?? "")
}

/// 着 and 了, in both scripts.
///
/// 过 is left out. It is an aspect particle after a verb, but a verb of its own
/// after one too, and 她怕过马路 lost `guò` to the particle's neutral tone when
/// it was in. Named `ASPECT_PARTICLES` in pinyinjs, where it is private;
/// renamed here because another file exports that name.
private let particleAspectParticles: Set<String> = ["着", "著", "了"]

/// The tag prefix jieba gives a verb, which is what an aspect particle follows.
private let verbTag = "v"

/// A word beginning with 着 or 了 does not start where the aspect particle does.
///
/// 她手里拿着花 came out `ná zháo huā` on the strength of 着花, and 终于还清了债
/// came out `huánqīng liǎo zhài` on 了债. After a verb it is the aspect
/// particle.
///
/// Only an untagged key is forbidden, so 着急, 着火 and 了解 are left to the
/// decode. 猜着了 and 睡着了 keep `zháo`, since the word there is 猜着 or 睡着
/// and does not start at the 着.
let aspectualParticle = EdgeRule(
    name: "aspectual-particle",
    verdictFor: { context in
        if !isUntaggedFrom(context, particleAspectParticles) {
            return .keep
        }
        let before = wordEndingAt(context, context.edge.from)
        return tagOf(context, before).hasPrefix(verbTag) ? .forbid : .keep
    }
)

/// The adverbial particle, which is the same in both scripts.
private let di: Set<String> = ["地"]

/// Whether a tag is one a word carries when the 地 after it is the adverbial
/// particle: `/^(?:a|z|d)/u`.
///
/// An adjective, a descriptive word or an adverb: 惆怅地, 悠哉地, 慢慢地. A verb
/// is left out, because 地 after a verb is far more often the ground.
private func isAdverbialTag(_ tag: String) -> Bool {
    guard let first = tag.unicodeScalars.first else {
        return false
    }
    return first == "a" || first == "z" || first == "d"
}

/// The numeral that starts a count said twice over: 一点儿一点儿, 一步一步.
private let one = "一"

/// Whether a tag is one of a reduplicated word that says how something is
/// done: `/^(?:d|z|i)/u`.
///
/// 慢慢 and 渐渐 are `d`, 悄悄 and 匆匆 are `z`, and 断断续续 is `i`.
private func isMannerTag(_ tag: String) -> Bool {
    guard let first = tag.unicodeScalars.first else {
        return false
    }
    return first == "d" || first == "z" || first == "i"
}

/// The reduplicated adverbs that say when or how often rather than how, and
/// stand in front of a 地震 or a 地铁 as readily as in front of the particle.
private let temporalReduplications: Set<String> = [
    "常常",
    "刚刚",
    "剛剛",
    "每每",
    "偏偏",
    "仅仅",
    "僅僅",
    "恰恰",
]

/// Whether the words ending at a position are a reduplication that 地 makes
/// into an adverbial.
///
/// A count said twice, 一点儿一点儿 or 一步一步, qualifies. A word that is
/// itself reduplicated, 慢慢 or 渐渐, qualifies where its tag makes it an adverb
/// of manner. Repeated characters alone are not enough: 学学 in 大学学地质 ends
/// a 大学.
private func isReduplicatedBefore(_ context: EdgeContext, _ at: Int) -> Bool {
    guard let word = wordEndingAt(context, at) else {
        return false
    }
    let characters = toCharacters(word)
    let length = characters.count
    if characters[js: 0] == one
        && length >= 2
        && context.characters.jsSlice(at - 2 * length, at - length).joined() == word
    {
        return true
    }
    let isDoubled =
        (length == 2 || length == 4)
        && characters[js: 0] == characters[js: 1]
        && characters[js: 2] == characters[js: 3]
    return isDoubled
        && isMannerTag(tagOf(context, word))
        && !temporalReduplications.contains(word)
}

/// A word beginning with 地 does not start where the adverbial particle does.
///
/// 她惆怅地望着窗外 came out `chóuchàng dì wàng` on the strength of 地望. After an
/// adjective or an adverb 地 is the particle and reads `de`.
///
/// Only an untagged key is forbidden there, since a tagged one such as 地方 can
/// follow an adjective as a noun: 这么大地方. After a reduplication any key is
/// forbidden, since the 地 after 一点儿一点儿 or 慢慢 is always the particle.
let adverbialDi = EdgeRule(
    name: "adverbial-di",
    verdictFor: { context in
        let characters = context.characters
        let edge = context.edge
        if edge.to - edge.from < 2 || !di.contains(characters[js: edge.from] ?? "") {
            return .keep
        }
        if isReduplicatedBefore(context, edge.from) {
            return .forbid
        }
        if !isUntaggedFrom(context, di) {
            return .keep
        }
        let before = wordEndingAt(context, edge.from)
        return isAdverbialTag(tagOf(context, before)) ? .forbid : .keep
    }
)
