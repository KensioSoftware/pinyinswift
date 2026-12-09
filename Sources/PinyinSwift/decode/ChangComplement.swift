// The port of pinyinjs's src/decode/chang-complement.ts.
//
// What can follow a 长 that is a length and cannot follow one that is growing.
// These settle a 长 from what comes after it and ask nothing about what comes
// before.

/// What can only follow a 长 that is a length.
///
/// A quality can be compared and intensified, and a growing cannot: 长一点,
/// 长极了, 长而美丽. 得 is absent because 长得很快 is the growing with its
/// complement.
private let compared: Set<String> = [
    "而",
    "一点",
    "一點",
    "点",
    "點",
    "一些",
    "些",
    "极了",
    "極了",
    "得多",
]

/// Whether what follows a 长 is a comparison or an intensifier.
func isCompared(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    var length = 1
    while length <= 2 {
        let after = characters.jsSlice(edge.to, edge.to + length).joined()
        if compared.contains(after) {
            return true
        }
        length += 1
    }
    return false
}

/// The tag jieba gives a numeral.
private let numeral = "m"

/// The units a length or a duration is given in.
///
/// Written out rather than taken from the 量词 tag: a numeral after a 长 is far
/// more often counting something else (新长两个校区, 总会长一职).
private let measuredIn: Set<String> = [
    "米",
    "公里",
    "千米",
    "厘米",
    "毫米",
    "公分",
    "英里",
    "英尺",
    "英寸",
    "尺",
    "寸",
    "里",
    "码",
    "秒",
    "分钟",
    "分鐘",
    "小时",
    "小時",
    "天",
    "周",
    "週",
    "年",
    "世纪",
    "世紀",
]

/// Whether a 长 is being given a measurement: 那条河长三百公里, 隧道长五公里.
///
/// A growing takes an aspect marker before a quantity (长了三厘米), which is the
/// 了 this never sees.
func isMeasured(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    for number in wordsStartingAt(context, edge.to) {
        if !tagOf(context, number).jsHasPrefix(numeral) {
            continue
        }
        let at = edge.to + toCharacters(number).count
        var length = 1
        while length <= 2 {
            if measuredIn.contains(characters.jsSlice(at, at + length).joined()) {
                return true
            }
            length += 1
        }
    }
    return false
}
