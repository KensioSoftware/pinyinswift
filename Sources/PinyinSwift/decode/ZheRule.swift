// The port of pinyinjs's src/decode/zhe-rule.ts: the 着 of 看着 and 想着, which
// is the verb's aspect and not half of a word.
//
// jieba counts 看着, 想着 and 穿着 as words, where each is the verb with the
// durative 着 after it, the same shape as 吃着, which jieba never counted.

/// The aspect particle, in both scripts.
private let zhe: Set<String> = ["着", "著"]

/// The verb-and-着 words that mean more than the verb doing it.
///
/// Each is one CC-CEDICT gives a sense of its own: 挨着 *near*, 有着 the
/// written *to have*, 活着 *alive*, 跟着 *immediately afterwards*, and 背着
/// *behind someone's back*.
private let lexical: Set<String> = [
    "挨着",
    "挨著",
    "有着",
    "有著",
    "活着",
    "活著",
    "跟着",
    "跟著",
    "背着",
    "背著",
]

/// The word whose noun is a word in its own right, *attire*, and the verb in
/// front of 着 otherwise.
private let attire: Set<String> = ["穿着", "穿著"]

/// The tag prefix jieba gives a verb.
private let verbTag = "v"

/// Whether a syllable is the particle's neutral `zhe`.
private func isNeutralZhe(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .zh && syllable?.final == .e && syllable?.tone == .neutral
}

/// What stands before 穿着 when it is the noun: 她的穿着很时髦, 不要以穿着判断人.
private let beforeAttire: Set<String> = ["的", "以"]

/// The locative after 穿着 when it is the noun: 他穿着上很不讲究.
private let afterAttire = "上"

/// Whether 穿着 stands where a noun does.
///
/// After 的 or 以, or before a 上 that opens no word of its own. 他穿着上衣 has
/// 上衣 there, and the 穿 is the verb.
private func isAttire(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    if !attire.contains(edge.text) {
        return false
    }
    if beforeAttire.contains(characters[js: edge.from - 1] ?? "") {
        return true
    }
    return characters[js: edge.to] == afterAttire
        && !zheOpensTaggedWord(context, edge.to)
}

/// Whether a tagged word of more than one character starts at a position.
private func zheOpensTaggedWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsStartingAt(context, at).contains { word in
        toCharacters(word).count > 1 && tagOf(context, word) != ""
    }
}

/// Whether a longer word would take the 着 or the verb once the pair is gone.
///
/// 看着手机 has 着手 starting at the 着, and 注意地看著 has the untagged
/// 注意地看 ending at the 看. Which word the character belongs to is a question
/// this rule cannot answer, so it leaves the decode as it was. A tagged word
/// ending at the verb is let through.
private func isClaimed(_ context: EdgeContext) -> Bool {
    let edge = context.edge
    return zheOpensTaggedWord(context, edge.from + 1)
        || wordsEndingAt(context, edge.from + 1).contains { word in
            toCharacters(word).count > 1 && tagOf(context, word) == ""
        }
}

/// A verb and its aspect 着 are two words, unless the pair means more.
///
/// The edge taken away is a verb of two characters whose second is 着 read
/// neutral `zhe`. 睡着 and 点着 are `zháo` and stay whole, as do 沉着 and 执着 in
/// `zhuó`. The prepositions 随着, 沿着 and 朝着 are tagged `p` and are not
/// reached. The verbs in ``lexical`` and 穿着 where it is the noun are kept.
let durativeZhe = EdgeRule(
    name: "durative-zhe",
    verdictFor: { context in
        let edge = context.edge
        if edge.to - edge.from != 2
            || !zhe.contains(edge.text.utf16Slice(1))
            || !edge.partOfSpeech.jsHasPrefix(verbTag)
            || !isNeutralZhe(edge.reading[js: 1])
            || lexical.contains(edge.text)
        {
            return .keep
        }
        return isAttire(context) || isClaimed(context) ? .keep : .forbid
    }
)
