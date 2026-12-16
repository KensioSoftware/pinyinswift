// The port of pinyinjs's src/orthography/number-counts.ts: the counts the
// two-character test of `countedMeasures` misses. A number of two characters
// or more with its measure word, and a measure word behind the last digit of
// a number.

/// The places of a number, in both scripts. A number that holds one is a
/// count. A number without one may be a date or a string of digits.
private let places: Set<String> = Set(unitValues.keys + ["萬", "億"])

/// Words that end in a measure word after a number and are kept whole. 十万位
/// is the hundred-thousands place and 九千岁 a title.
private let lexicalNumbers: Set<String> = [
    "十万位", "十萬位", "百万位", "百萬位", "九千岁", "九千歲",
]

/// Whether a word is a number of two characters or more and a measure word.
///
/// The dictionary holds 十二个 and 十二层 as words. The number has to hold a
/// place. 三八节 and 五一节 are dates and keep their words, and a proper noun
/// such as 二十一条 keeps its word too.
func isLongCount(_ word: DecodedWord) -> Bool {
    let characters = toCharacters(word.text)
    let numerals = characters.jsSlice(0, -1)
    return numerals.count > 1
        && !word.isProperNoun
        && measureWords.contains(characters.jsAt(-1) ?? "")
        && isNumeralPhrase(numerals)
        && numerals.contains { places.contains($0) }
        && !lexicalNumbers.contains(word.text)
}

/// The digits that carry a number on after a place, as the 二 of 十二 does.
private let carryingDigits: Set<String> = Set(toCharacters("一二三四五六七八九"))

/// What a number counts besides the listed measure words, where the number
/// ends in a place.
///
/// 级 is added, and so are the measure words ``measureWords`` leaves out for
/// the words they make with a digit. 二级 is *second-class* and 一口 *flatly*.
/// After 十 each is a digit and a measure word.
private let measuresAfterPlace: Set<String> = measureWords.union(toCharacters("级級口道行面分手方"))

/// Whether a word is the last digit of the number in front and a measure word.
///
/// 十二级台风 decodes as 十, 二级 and 台风, and 十三级 as 十 and 三级. A number
/// that ends in a place reads on into the digit after it. The digit belongs to
/// the number and the measure word stands apart (`shí'èr jí táifēng`).
func isCountTail(_ word: DecodedWord, _ previous: DecodedWord?) -> Bool {
    let characters = toCharacters(word.text)
    guard characters.count == 2, word.separator == nil, let previous else {
        return false
    }
    let before = toCharacters(previous.text)
    return carryingDigits.contains(characters[0])
        && measuresAfterPlace.contains(characters[1])
        && isNumeralPhrase(before)
        && places.contains(before.jsAt(-1) ?? "")
}
