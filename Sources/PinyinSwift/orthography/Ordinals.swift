// The port of pinyinjs's src/orthography/ordinals.ts: the 第 of an ordinal.
//
// GB/T 16159 6.1.5.3 joins 第 to the numeral after it with a hyphen, 第一天
// `dì-yī tiān`. The decode reads many of these as dictionary words, 第一 among
// them.

/// Write a 第 word as 第, its number with a hyphen, and a measure word after.
///
/// 第一 becomes 第 and -一, and 第一次 becomes 第, -一 and 次. A word with
/// anything else after the number is left whole: 第三方 is *a third party* and
/// 第一线 *the front line*. So is one the decode cut through the middle of its
/// number: 第一百五十六 comes as 第一 and 百五十六, and the 一 of 第一 was read
/// as an ordinal's `yī`, which a hyphen would turn into the `yì` of 一百.
private func ordinalParts(_ word: DecodedWord, _ next: DecodedWord?) -> [DecodedWord] {
    let characters = toCharacters(word.text)
    let following = toCharacters(next?.text ?? "").first ?? ""
    let last = characters.jsAt(-1) ?? ""
    let hasMeasure = characters.count > 2 && measureWords.contains(last)
    // A measure word closes the number, so a number after it is another one.
    if characters.first != ordinalDi || (!hasMeasure && ordinalNumbers.contains(following)) {
        return [word]
    }
    let number = hasMeasure ? characters.jsSlice(1, -1) : characters.jsSlice(1)
    guard isOrdinalNumber(number), let (prefix, rest) = splitAt(word, 1) else {
        return [word]
    }
    var counted: [DecodedWord] = [rest]
    if hasMeasure {
        guard let (numberWord, measure) = splitAt(rest, number.count) else {
            return [word]
        }
        counted = [numberWord, measure]
    }
    var hyphenated = counted[0]
    hyphenated.separator = .hyphen
    return [prefix, hyphenated] + counted.jsSlice(1)
}

/// 第一 is `dì-yī`: 第 takes a hyphen before the number it orders.
///
/// GB/T 16159 6.1.3. The number may come as part of the 第 word (第一, 第一次)
/// or as a word of its own after a bare 第 (第 二十三), and either way is
/// joined to it with the hyphen.
let ordinalHyphen = GroupingRule(
    name: "ordinal-hyphen",
    apply: { words, _, _ in
        var grouped: [DecodedWord] = []
        var at = 0
        while at < words.count {
            let word = words[at]
            if let counted = countedOrdinalAt(words, at) {
                grouped += counted.words
                at += counted.consumed
                continue
            }
            let isAfterOrdinal =
                words[js: at - 1]?.text == ordinalDi
                && word.separator == nil
                && isOrdinalNumber(toCharacters(word.text))
            if isAfterOrdinal {
                var hyphenated = word
                hyphenated.separator = .hyphen
                grouped.append(hyphenated)
            } else {
                grouped += ordinalParts(word, words[js: at + 1])
            }
            at += 1
        }
        return grouped
    }
)
