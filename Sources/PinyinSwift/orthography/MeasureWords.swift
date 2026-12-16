// The port of pinyinjs's src/orthography/measure-words.ts: a number and the
// measure word it counts with.
//
// GB/T 16159 6.1.3 writes a numeral apart from its measure word, 一顿饭 `yí
// dùn fàn`. The decode reads many of these as dictionary words, 一顿 among
// them, and the dictionary's tags cannot pick them out: 顿 is tagged as a
// measure word, 只 as an adverb and 条 as a noun.

/// The numerals a counted word starts with.
///
/// 二 is left out, since a count of two takes 两: 二次 is *secondary* and 二代
/// *the second generation*. 半 is left out too, since 半天 and 半年 are words
/// of their own.
private let countingNumerals: Set<String> = Set(toCharacters("一三四五六七八九十两兩几幾"))

/// Numeral and measure pairs written as one word because they are one.
///
/// 一些 and 一点 are *some* and *a little*, 一下 a verbal measure the standard
/// writes solid. 一点 is also one o'clock, which this leaves alone. 四声 is
/// the four tones.
private let lexicalCounts: Set<String> = ["一些", "一點", "一点", "一下", "一切", "四声", "四聲"]

/// Whether a word is a numeral and a measure word, and nothing else.
private func isCount(_ word: DecodedWord) -> Bool {
    let characters = toCharacters(word.text)
    return characters.count <= 2
        && countingNumerals.contains(characters[js: 0] ?? "")
        && measureWords.contains(characters[js: 1] ?? "")
        && !lexicalCounts.contains(word.text)
}

/// 多, which makes a number a rough one: 一百多个 is *a hundred or so*.
private let roughly = "多"

/// What a rough number counts besides the listed measure words. 多年 alone is
/// *many years*, a word, and after a number it is 多 and 年.
private let roughMeasures: Set<String> = measureWords.union(["年"])

private let ge: Set<String> = ["个", "個"]
private let person: Set<String> = ["个人", "個人"]

/// Whether a word is a number written in 汉字, such as 一百 or 二十.
private func isNumber(_ word: DecodedWord?) -> Bool {
    guard let word else {
        return false
    }
    return toCharacters(word.text).allSatisfy { quantityCharacters.contains($0) }
}

/// Whether a word is 多 and a measure word after a number.
///
/// 一百多个 is `yībǎi duō gè` (6.1.5.6). The dictionary holds 多个, 多岁,
/// 多年 and 多次 as words, which they are where no number stands in front
/// (多年以来).
private func isRoughCount(_ word: DecodedWord, _ previous: DecodedWord?) -> Bool {
    let characters = toCharacters(word.text)
    return characters.count == 2
        && characters[0] == roughly
        && roughMeasures.contains(characters[1])
        && isNumber(previous)
}

/// Whether a 个人 is the measure word and 人 after a rough number.
///
/// 十多个人 decodes as 十, 多 and 个人, *individual*. The decode's own rule
/// for a counted 个人 stops at a rough number (see GeRule.swift).
private func isCountedPerson(
    _ word: DecodedWord, _ previous: DecodedWord?, _ before: DecodedWord?
) -> Bool {
    person.contains(word.text) && previous?.text == roughly && isNumber(before)
}

/// The parts of a count, with 个 in its fourth tone.
///
/// The standard prints the measure word 个 as `gè` after any number (两个人
/// `liǎng gè rén`, 一百多个 `yībǎi duō gè`). The dictionary reads it toneless
/// in 多个 and 几个.
private func partsOf(_ word: DecodedWord) -> [DecodedWord] {
    guard let (head, tail) = splitAt(word, toCharacters(word.text).count - 1) else {
        return [word]
    }
    return [head, tail].map { part in
        guard ge.contains(part.text) else {
            return part
        }
        var counted = part
        counted.reading = part.reading.map { syllable in
            guard syllable.tone == .neutral else {
                return syllable
            }
            var toned = syllable
            toned.tone = .fourth
            return toned
        }
        return counted
    }
}

/// 一顿 is `yí dùn`: the numeral is written apart from its measure word.
///
/// The parts keep the decode's readings, and the 一 sandhi comes out the same
/// as before. A 个 the dictionary reads toneless inside the word takes its
/// fourth tone (see ``partsOf(_:)``). 多 and a measure word after a number
/// divide the same way, and so does a longer number the dictionary holds with
/// its measure word (十二个 `shí'èr gè`). A digit that carries on the number
/// in front leaves its measure word too (see ``isCountTail(_:_:)``), and the
/// number rule then writes the number as one word.
let countedMeasures = GroupingRule(
    name: "counted-measures",
    apply: { words, _, _ in
        words.enumerated().flatMap { at, word -> [DecodedWord] in
            isCount(word)
                || isLongCount(word)
                || isCountTail(word, words[js: at - 1])
                || isRoughCount(word, words[js: at - 1])
                || isCountedPerson(word, words[js: at - 1], words[js: at - 2])
                ? partsOf(word)
                : [word]
        }
    }
)
