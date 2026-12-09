// The port of pinyinjs's src/orthography/number-cut.ts: what a number written
// in 汉字 is made of, for `numberWords` to recut.

/// The 汉字 a number is written with here: the quantities, and 几 asking for
/// one.
private let numberCharacters: Set<String> = quantityCharacters.union(["几", "幾"])

/// The places, whose presence makes a number counted rather than read out.
private let placeCharacters: Set<String> = Set(unitValues.keys + ["萬", "億"])

/// The words a number is written apart from: 三号, 二十五日, 三周, 一千年.
private let apartUnits: Set<String> = ["号", "號", "日", "周", "週", "年"]

/// The units that stay apart even when the decode wrote them into a single
/// word with their number. 千年 on its own is a millennium and keeps its word.
let alwaysApart: Set<String> = ["号", "號", "日", "周", "週"]

/// Words ending in a unit that mean something else. 四周 is all around far
/// more often than it is four weeks.
let keptWhole: Set<String> = ["四周", "四週"]

/// Words written in number characters that are not numbers. 万一 is "in
/// case".
private let lexicalWords: Set<String> = ["万一", "萬一"]

/// The word a month is: 十二月 is `shí'èryuè`.
let month = "月"

/// The characters a year read digit by digit holds where it has no 年 after it.
private let zeros: Set<String> = ["零", "〇"]

/// The digits in order of value, with 〇 written for zero as well as 零. 两 is
/// absent, since 一两年 and 两三年 are rough counts rather than years.
private let digits: [String] = toCharacters(digitCharacters) + ["〇"]

/// The 汉字 a number's 几 is written with, which never names a month.
private let numberAsking: Set<String> = ["几", "幾"]

/// A word made of number characters, with at most one unit after them.
struct NumberWord: Sendable {
    let word: DecodedWord
    let characters: [String]
    let unit: String?
}

/// `DIGITS.indexOf(character)`: the position of a digit, or -1.
private func digitIndex(_ character: String) -> Int {
    digits.firstIndex { $0.isIdentical(to: character) } ?? -1
}

/// Read a word as a number and its unit, where it is one.
///
/// Only a word with one syllable per character can be recut, so 儿化 is left
/// alone.
func asNumber(_ word: DecodedWord) -> NumberWord? {
    let characters = toCharacters(word.text)
    if word.reading.count != characters.count || lexicalWords.contains(word.text) {
        return nil
    }
    let last = characters.jsAt(-1) ?? ""
    let unit: String? = last.isIdentical(to: month) || apartUnits.contains(last) ? last : nil
    let numerals = unit == nil ? characters : characters.jsSlice(0, -1)
    if numerals.isEmpty || !numerals.allSatisfy({ numberCharacters.contains($0) }) {
        return nil
    }
    return NumberWord(word: word, characters: characters, unit: unit)
}

/// Whether a word is a unit standing on its own, as 年 does after 一九八六.
func isUnitWord(_ word: DecodedWord) -> Bool {
    word.separator == nil
        && word.reading.count == 1
        && (word.text.isIdentical(to: month) || apartUnits.contains(word.text))
}

/// Where a number's characters divide into words, as the length of each.
///
/// A counted number is one word. A number with no place in it is a string of
/// digits when it is a year or holds a zero, and each digit is then a word of
/// its own. Anything else with no place is left as the decode had it.
private func numberCut(_ numerals: [String], _ unit: String?) -> [Int]? {
    if numerals.count == 1 || numerals.contains(where: { placeCharacters.contains($0) }) {
        return [numerals.count]
    }
    if !numerals.allSatisfy({ digitIndex($0) != -1 }) {
        return nil
    }
    let isYear = unit.map { $0.isIdentical(to: "年") } == true && !isApproximate(numerals)
    if isYear || numerals.contains(where: { zeros.contains($0) }) {
        return numerals.map { _ in 1 }
    }
    return nil
}

/// Whether two digits give a rough number rather than spell one out.
///
/// 三四年 is three or four years. 九八年 is the year 98.
private func isApproximate(_ numerals: [String]) -> Bool {
    let first = numerals[js: 0] ?? ""
    let second = numerals[js: 1] ?? ""
    let rest = numerals.jsSlice(2)
    return rest.isEmpty && digitIndex(second) == digitIndex(first) + 1
}

/// The words a number and its unit are written as, by length, and which of
/// them is the unit. `nil` where the number is left as the decode cut it.
///
/// 月 joins a counted number to make a month. 几月 asks which month and stays
/// two words, and so does a month after a string of digits.
func wordLengths(_ characters: [String], _ unit: String?) -> (lengths: [Int], unitAt: Int)? {
    let numerals = unit == nil ? characters : characters.jsSlice(0, -1)
    guard let cut = numberCut(numerals, unit) else {
        return nil
    }
    if let unit, unit.isIdentical(to: month),
        cut.count == 1,
        !numerals.contains(where: { numberAsking.contains($0) })
    {
        return ([characters.count], -1)
    }
    return unit == nil ? (cut, -1) : (cut + [1], cut.count)
}
