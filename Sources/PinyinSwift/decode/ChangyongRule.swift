// The port of pinyinjs's src/decode/changyong-rule.ts.
//
// The 常用 that is 常 *often* and the verb 用 *use*, and not the adjective *in
// common use*. 我常用微博看新闻 holds the adverb in front of 用 taking an
// object, and the decode read it as the adjective.

/// The word, which is written the same in both scripts.
private let inCommonUse: Set<String> = ["常用"]

/// The words in front of 常用 that make it describe something: a degree word
/// (很常用, 越来越常用) or 是 (是常用的). The adverb 常 takes none of them.
private let beforeAdjective: Set<String> = [
    "很",
    "最",
    "更",
    "挺",
    "较",
    "較",
    "比较",
    "比較",
    "非常",
    "十分",
    "相当",
    "相當",
    "越来越",
    "越來越",
    "是",
]

/// The measure words that leave 常用 describing the noun they count:
/// 一个常用工具, 一种常用的方法.
///
/// Named `changyongMeasures` because dry-gan-words exports `MEASURES`.
private let changyongMeasures = Set(toCharacters("个個种種些项項类類款套"))

/// What can follow the adjective and not the verb: 常用的, 常用于, and the end
/// of the run.
private let afterAdjective: Set<String> = ["的", "于", "於", ""]

/// The characters after 常用 that make it one of the vocabulary nouns:
/// 常用词, 常用字, 常用语.
private let vocabulary = Set(toCharacters("词詞字语語"))

/// The tag prefix jieba gives an adverb.
private let adverbTag = "d"

/// The tag prefix jieba gives a verb.
private let verbTag = "v"

/// The last UTF-16 code unit of a word, as `word.at(-1)` reads it, or `nil`
/// for the empty string. A lone surrogate becomes U+FFFD.
private func lastCodeUnit(_ word: String) -> String? {
    let length = word.utf16.count
    return length == 0 ? nil : word.utf16Slice(length - 1)
}

/// Whether a longer word other than an adverb ends at the 常, and would take it
/// once 常用 is gone.
///
/// 文学作品中常用夜来香 is 中 and then 常 用, and taking the edge away let 中常
/// take the 常. An adverb is let through (时常常用 is 时 常常 用). Only a tagged
/// word counts.
private func isClaimed(_ context: EdgeContext, _ from: Int) -> Bool {
    wordsEndingAt(context, from + 1).contains { word in
        let tag = tagOf(context, word)
        return word.utf16.count > 1 && tag != "" && !tag.jsHasPrefix(adverbTag)
    }
}

/// Whether the context at a 常用 says it is the adjective.
private func isAdjective(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    let next = context.characters[js: to] ?? ""
    if afterAdjective.contains(next) || vocabulary.contains(next) {
        return true
    }
    // A run that starts with 常用 has no subject for 常 to be the adverb of,
    // and is more often a heading or a list: 常用工具, 常用字.
    if from == 0 {
        return true
    }
    // A verb in front has 常用 describe its object: 掌握常用词汇, 学习常用工具.
    // The longest word is asked, since 父亲 ends in 亲, which can be a verb.
    if tagOf(context, wordEndingAt(context, from)).jsHasPrefix(verbTag) {
        return true
    }
    return wordsEndingAt(context, from).contains { word in
        beforeAdjective.contains(word) || changyongMeasures.contains(lastCodeUnit(word) ?? "")
    }
}

/// 常用 is taken apart where 用 has an object and 常 is the adverb in front of
/// it.
///
/// The adjective is kept after a verb, a degree word, a 是 or a measure word,
/// before a 的, a 于, a 词, 字 or 语 or the end of the run, and at the start of
/// the run. Where a word other than an adverb already ends at the 常, the
/// decode is left as it was. The readings are `cháng yòng` either way, so this
/// changes the segmentation and the spacing.
let verbalChangyong = EdgeRule(
    name: "verbal-changyong",
    verdictFor: { context in
        let edge = context.edge
        return inCommonUse.contains(edge.text)
            && !isClaimed(context, edge.from)
            && !isAdjective(context, edge.from, edge.to)
            ? .forbid
            : .keep
    }
)
