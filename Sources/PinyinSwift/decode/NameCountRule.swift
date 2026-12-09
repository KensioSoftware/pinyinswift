// The port of pinyinjs's src/decode/name-count-rule.ts: the proper noun that
// is really a number and the 量词 counting with it.
//
// 三本 is a Japanese surname and 堵墙 a place, and jieba tags both as names. In
// running text they are 三本书 and 一堵墙, and the decode read them as one
// word. `countedMeasure` finds the 量词 by its tag, and 本 is tagged `r` and 堵
// `v`, so it never sees these two.

/// Whether a tag is one jieba gives a person, a place or another proper name:
/// `/^n[rsz]/u`.
///
/// Asked as well as the proper-noun flag, because a word only jieba tags as a
/// name keeps the tag and loses the flag.
private func isNameTag(_ tag: String) -> Bool {
    let scalars = Array(tag.unicodeScalars)
    return scalars.count >= 2 && scalars[0] == "n" && "rsz".unicodeScalars.contains(scalars[1])
}

/// The 量词 the dictionary does not tag `q` and a proper noun has taken in.
///
/// Kept to the two the corpus shows. A wider set would reach names such as
/// 四川, whose 川 is no 量词 at all.
private let untaggedMeasures: Set<String> = ["本", "堵"]

/// The titles that follow a surname, in both scripts.
///
/// 三本先生 is Mr Sanbon, and a title after the name says the name is meant.
private let titles: Set<String> = [
    "先生",
    "小姐",
    "女士",
    "太太",
    "老师",
    "老師",
    "同学",
    "同學",
]

/// Whether a character is a numeral, or 几 asking how many.
private func isNumeral(_ character: String?) -> Bool {
    guard let character else {
        return false
    }
    return quantityCharacters.contains(character)
        || character == "几"
        || character == "幾"
}

/// A proper noun is taken apart where its 量词 is counting with a number.
///
/// Two shapes are caught. The name starts with the number and the 量词 follows
/// (三本书) and no title follows, or the name starts with the 量词 and the
/// number is just in front of it (一堵墙).
let countedName = EdgeRule(
    name: "counted-name",
    verdictFor: { context in
        let characters = context.characters
        let edge = context.edge
        if !edge.isProperNoun && !isNameTag(edge.partOfSpeech) {
            return .keep
        }
        let first = characters[js: edge.from]
        let second = characters[js: edge.from + 1]
        let startsWithCount =
            isNumeral(first)
            && untaggedMeasures.contains(second ?? "")
            && !titles.contains(wordStartingAt(context, edge.to) ?? "")
        let followsCount =
            untaggedMeasures.contains(first ?? "")
            && isNumeral(characters[js: edge.from - 1])
        return startsWithCount || followsCount ? .forbid : .keep
    }
)
