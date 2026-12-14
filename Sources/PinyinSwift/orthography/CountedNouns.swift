// The port of pinyinjs's src/orthography/counted-nouns.ts: words made of a
// measure word or a rough count and the word after it, which the decode
// prefers to the number in front.
//
// 十几个人 decodes as 十几 and 个人, *individual*, and 一百多个 as 一百 and
// 多个. After a number each is two words (6.1.5.6): `shíjǐ gè rén`, `yībǎi duō
// gè`.

private let countedPairs: Set<String> = ["个人", "個人", "家人", "多个", "多個", "来个", "來個"]

/// Whether a word is a number, written only in numerals.
private func isNumberWord(_ word: DecodedWord?) -> Bool {
    guard let word else {
        return false
    }
    return isNumeralPhrase(toCharacters(word.text))
}

/// 十几个人 is `shíjǐ gè rén`: a measure word after a number is a word of its
/// own.
let countedNouns = GroupingRule(
    name: "counted-nouns",
    apply: { words, _, _ in
        words.enumerated().flatMap { at, word -> [DecodedWord] in
            guard countedPairs.contains(word.text), isNumberWord(words[js: at - 1]),
                let split = splitAt(word, 1)
            else {
                return [word]
            }
            return [split.0, split.1]
        }
    }
)
