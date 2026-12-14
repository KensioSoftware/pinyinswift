// The port of pinyinjs's src/numerals/number-parts.ts: the words a counted
// number is written in.
//
// GB/T 16159-2012 6.1.5.2 and 6.1.5.3 write the whole numbers from 十一 to
// 九十九 as one word, and 百, 千, 万 and 亿 joined to a single digit before
// them. 万 and 亿 after a larger number are words of their own, and so is 零:
//
// - 三百五十六 is `sānbǎi wǔshíliù`
// - 六十三亿七千二百六十八万四千零九十五 is `liùshísān yì qīqiān èrbǎi
//   liùshíbā wàn sìqiān líng jiǔshíwǔ`
//
// 6.1.5.6 joins two neighbouring digits that give a rough number with a
// hyphen, as in 七八个 `qī-bā gè` and 十七八岁 `shíqī-bā suì`, and the same
// for two places side by side (亿万 `yì-wàn`, 千百 `qiān-bǎi`).

/// One written word of a number: how many characters, and whether it follows
/// the word before it with a hyphen.
struct NumberPart: Sendable, Equatable {
    let length: Int
    let isHyphenated: Bool
}

/// The pairs of places that give a rough number.
private let roughPlaces: Set<String> = ["亿万", "億萬", "千百"]

/// The words a counted number is written in, or nil where the characters are
/// not one.
func countedParts(_ numerals: [String]) -> [NumberPart]? {
    if roughPlaces.contains(numerals.joined()) {
        return [
            NumberPart(length: 1, isHyphenated: false),
            NumberPart(length: 1, isHyphenated: true),
        ]
    }
    var cutter = NumberCutter()
    for character in numerals where !cutter.take(character) {
        return nil
    }
    return cutter.finish()
}
