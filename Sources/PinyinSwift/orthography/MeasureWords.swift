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

/// The measure words written apart from the numeral before them, in both
/// scripts.
///
/// A list, because the class is closed and the tags do not mark it. Measure
/// words that make another word with 一 are left out: 一口 is also *flatly*,
/// 一道 *together*, 一行 *a party*, 一面 *at the same time*, 一分 is in 十分
/// *very*, and 一手 and 一方 are nouns. 年, 号, 日 and 周 are the number rule's
/// (see NumberGrouping.swift).
let measureWords: Set<String> = Set(
    toCharacters(
        "个個只隻条條本张張顿頓次件位天杯碗份句步封支枝段场場遍部片套块塊间間根班双雙门門"
            + "群眼刻篇副头頭声聲代堆股对對排番层層匹束种種列阵陣盏盞卷团團滴叠疊宗局席幕台臺"
            + "尊桩樁则則记記拳脚腳招尺寸岁歲回趟名届屆轮輪章节節课課页頁集辆輛首把棵座所"
    )
)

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

/// 一顿 is `yí dùn`: the numeral is written apart from its measure word.
///
/// The parts keep the decode's readings, and the 一 sandhi comes out the same
/// as before.
let countedMeasures = GroupingRule(
    name: "counted-measures",
    apply: { words, _, _ in
        words.flatMap { word -> [DecodedWord] in
            guard isCount(word), let split = splitAt(word, 1) else {
                return [word]
            }
            return [split.0, split.1]
        }
    }
)
