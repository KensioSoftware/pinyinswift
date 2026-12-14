// The port of pinyinjs's src/decode/yi-names.ts.
//
// The 一 that names a date, a floor, a year or a class, and so keeps its tone.
// These rules read the 汉字 alone and have no spelling fallback.

/// The places, which make the 一 before them a count: 一零一百 counts its
/// hundred.
private let placeCharacters: Set<String> = numeralCharacters.union(["亿", "億"])

/// The digits a 一 can stand beside when a number is read digit by digit.
///
/// 一 itself is absent from the side before: the second 一 of 唯一一个 counts
/// the 个.
let yiDigitCharacters: Set<String> = [
    "〇",
    "零",
    "二",
    "三",
    "四",
    "五",
    "六",
    "七",
    "八",
    "九",
]

/// The 汉字 a 一 names a position with rather than counts: 一月, 一号, 一楼.
let namedByOne: Set<String> = ["月", "号", "號", "楼", "樓"]

/// Whether a 一 names a date, a floor, a year or a class rather than counting.
///
/// - A month, a day, a number or a floor: 一月, 一号, 一楼, but not 大一号.
/// - A day of the month after 月: 十月一日.
/// - A digit in a number read digit by digit: 二零零一年, 一九八六年, but not
///   一二百.
/// - A grade or a class: 一年级, 三年级一班.
func isNamingNumber(_ characters: [String?], _ at: Int) -> Bool {
    let before: String? = characters[js: at - 1] ?? nil
    guard let after: String = characters[js: at + 1] ?? nil else {
        return false
    }
    // 之一 is *one of*, and the 一 of 三分之一 a numerator. Neither counts what
    // follows. The 一 of 百分之一百 opens the number 一百 and counts its 百.
    if before == "之" {
        let twoBefore: String? = characters[js: at - 2] ?? nil
        return !(twoBefore == "分" && placeCharacters.contains(after))
    }
    if namedByOne.contains(after) {
        return before != "大" && before != "小"
    }
    if after == "日" || after == "号" || after == "號" {
        return before == "月"
    }
    if let before, yiDigitCharacters.contains(before) {
        return !placeCharacters.contains(after)
    }
    // The second 一 of 二零一一年 is a digit too. The second 一 of 唯一一个
    // counts the 个, so a 一 before it only names where a year or a digit
    // follows.
    if before == yiCharacter && (after == "年" || yiDigitCharacters.contains(after)) {
        return true
    }
    if yiDigitCharacters.contains(after) || after == yiCharacter {
        let next: String? = characters[js: at + 2] ?? nil
        return next == nil || !placeCharacters.contains(next!)
    }
    if after == "年" {
        let next: String? = characters[js: at + 2] ?? nil
        return next == "级" || next == "級"
    }
    return (before == "级" || before == "級") && after == "班"
}
