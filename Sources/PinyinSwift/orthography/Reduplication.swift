// The port of pinyinjs's src/orthography/reduplication.ts.

/// Whether four characters repeat as AABB, with A and B different.
///
/// 干干净净 and 高高兴兴 do; 一一得一 does not.
private func isAabb(_ characters: [String]) -> Bool {
    let first = characters[js: 0]
    let second = characters[js: 1]
    let third = characters[js: 2]
    let fourth = characters[js: 3]
    return characters.count == 4
        && isSame(first, second)
        && isSame(third, fourth)
        && !isSame(first, third)
}

/// `===` on two possibly undefined strings, by code unit.
private func isSame(_ left: String?, _ right: String?) -> Bool {
    switch (left, right) {
    case (nil, nil):
        true
    case (let left?, let right?):
        left.isIdentical(to: right)
    default:
        false
    }
}

/// The 重叠 hyphen inside a four-character AABB word.
///
/// GB/T 16159 6.1.3 writes 干干净净 as `gāngān-jìngjìng`. The word must have
/// reached the rule as one decoded word, and a proper noun is left alone.
let aabbReduplication = GroupingRule(
    name: "aabb-reduplication",
    apply: { words, _, _ in
        words.flatMap { word in
            word.isProperNoun || !isAabb(toCharacters(word.text))
                ? [word]
                : hyphenate(word, 2)
        }
    }
)

/// Whether two words are the same word repeated: 研究研究.
///
/// Two characters each, because a one-character repeat is a different rule:
/// 看看 is `kànkan`. Nothing is asked of the part of speech.
private func isRepeat(_ word: DecodedWord, _ previous: DecodedWord) -> Bool {
    word.text.isIdentical(to: previous.text)
        && word.isKnown
        && !word.isProperNoun
        && toCharacters(word.text).count == 2
        && word.separator == nil
}

/// The 重叠 hyphen between a repeated two-character word: 研究研究 is
/// `yánjiū-yánjiū`.
///
/// The ABAB words the dictionary does hold decode as one word and are not
/// touched.
let ababReduplication = GroupingRule(
    name: "abab-reduplication",
    apply: { words, _, _ in
        words.enumerated().map { at, word in
            let previous = words[js: at - 1]
            if let previous, isRepeat(word, previous) {
                var hyphenated = word
                hyphenated.separator = .hyphen
                return hyphenated
            }
            return word
        }
    }
)
