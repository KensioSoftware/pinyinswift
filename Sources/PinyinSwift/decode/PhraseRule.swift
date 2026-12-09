// The port of pinyinjs's src/decode/phrase-rule.ts: words jieba counts that a
// learner reads as two or three: 好多了, 太好了 and a pronoun's 家.
//
// 妈妈好多了 is "Mum is much better", and the decode read 好多 "a great many".
// 太好了 is 太, 好 and 了, and jieba counts it as one idiom. 我家 and 他家 were
// words where 你家 and 她家 came out as the pronoun and 家.

/// 好多, which is "a great many" except before the 了 of a change.
private let haoduo: Set<String> = ["好多"]

/// The 了 that follows 好多 when it means "much better".
private let le: Set<String> = ["了"]

/// The aspect a verb carries before an object of 好多: 吃了好多了 is "eaten a
/// great deal already", and 好多 is the amount.
private let aspectBefore = Set(toCharacters("了过過"))

/// The phrases jieba counts as one word that are their characters' words.
private let composed: Set<String> = ["太好了"]

/// The pronouns before 家, whose 家 is the home or family they have.
///
/// 咱家 is left out. CC-CEDICT gives it as "I" in early vernacular as well as
/// "our home", and it is a word in its own right.
private let pronouns = Set(toCharacters("我你他她它您俺"))
private let jia = "家"

/// Whether a tagged word of more than one character starts at a position.
///
/// 好多了解 has 了解 starting at its 了, which is no particle. Named
/// `opensTaggedWord` in pinyinjs, where it is private; renamed here because
/// decode/VerbalFrame.swift exports that name.
private func phraseOpensTaggedWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsStartingAt(context, at).contains { word in
        toCharacters(word).count > 1 && tagOf(context, word) != ""
    }
}

/// Whether a 好多 is "much better": before a 了 that is the particle, and
/// after no aspect that would make it a verb's object.
private func isMuchBetter(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    return haoduo.contains(edge.text)
        && le.contains(characters[js: edge.to] ?? "")
        && !phraseOpensTaggedWord(context, edge.to)
        && !aspectBefore.contains(characters[js: edge.from - 1] ?? "")
}

/// The tag jieba gives an abbreviation, which 家小 "wife and children" carries.
private let abbreviationTag = "j"

/// Whether an edge is a pronoun and 家.
///
/// Not where an abbreviation starts at the 家: 我家小的不喜欢去看牙 would hand
/// 家小 the 家. 家人, 家里 and 家乡 are welcome to it, since 我 家人 is what the
/// sentence says.
private func isPronounsHome(_ context: EdgeContext) -> Bool {
    let edge = context.edge
    let parts = toCharacters(edge.text)
    let pronoun = parts[js: 0] ?? ""
    let jiaPart = parts[js: 1]
    let rest = parts.jsSlice(2)
    return pronouns.contains(pronoun)
        && jiaPart == jia
        && rest.isEmpty
        && !wordsStartingAt(context, edge.from + 1).contains(where: { word in
            tagOf(context, word).hasPrefix(abbreviationTag)
        })
}

/// 好多 before the 了 of a change, 太好了, and a pronoun's 家 are taken apart.
///
/// The readings are the same either way, so this changes the segmentation and
/// the spacing. A 好多 after 了 or 过 is the amount a verb took and is kept, as
/// is one whose 了 opens 了解.
let composedPhrase = EdgeRule(
    name: "composed-phrase",
    verdictFor: { context in
        composed.contains(context.edge.text)
            || isMuchBetter(context)
            || isPronounsHome(context)
            ? .forbid
            : .keep
    }
)
