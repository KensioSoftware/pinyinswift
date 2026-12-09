// The port of pinyinjs's src/numerals/numeral-shapes.ts.
//
// The shapes a number takes in running text: what counts as a number, what
// follows one and changes how it is said, and the bounds a time is written
// within. Text.swift walks a text against them.

/// One match of `numberShape`, at a UTF-16 offset as `match.index` gives it.
struct NumberShapeMatch: Hashable, Sendable {
    let text: String
    let index: Int
}

/// `/\d[\d,]*(?:\.\d+)?/gu`, matched by hand.
struct NumberShape: Sendable {
    /// `text.matchAll(NUMBER)`, every match in order.
    func matches(in text: String) -> [NumberShapeMatch] {
        let units = Array(text.utf16)
        var found: [NumberShapeMatch] = []
        var at = 0
        while at < units.count {
            guard isDigitUnit(units[at]) else {
                at += 1
                continue
            }
            let from = at
            at += 1
            while at < units.count, isDigitUnit(units[at]) || units[at] == 0x2C {
                at += 1
            }
            if at + 1 < units.count, units[at] == 0x2E, isDigitUnit(units[at + 1]) {
                at += 2
                while at < units.count, isDigitUnit(units[at]) {
                    at += 1
                }
            }
            found.append(
                NumberShapeMatch(
                    text: String(decoding: units[from..<at], as: UTF16.self), index: from)
            )
        }
        return found
    }
}

/// A number as it appears in running text: digits, with the separators a
/// writer uses and an optional decimal part.
let numberShape = NumberShape()

/// The percent signs a number can carry, half-width and full-width.
let percent: Set<String> = ["%", "％"]

/// Marks that make the digits beside them an identifier rather than a
/// quantity: 6:30, 3202－5625, COVID-19. A digit run touching one is left as
/// it was written.
let identifier: Set<String> = [":", "：", "-", "－", "—", "–", "/", "／"]

/// One match of `time`.
struct TimeShapeMatch: Hashable, Sendable {
    /// `found[0]`, the whole time as written.
    let text: String
    /// `found[1]`, the hour digits.
    let hours: String
    /// `found[2]`, the minute digits.
    let minutes: String
}

/// `/(\d{1,2})[:：](\d{2})(?!\d)/duy`, matched by hand.
struct TimeShape: Sendable {
    /// `TIME.lastIndex = from; TIME.exec(text)`: a match starting exactly at
    /// the UTF-16 offset `from`, or `nil`.
    func exec(_ text: String, _ from: Int) -> TimeShapeMatch? {
        let units = Array(text.utf16)
        if from < 0 || from > units.count {
            return nil
        }
        // `\d{1,2}` is greedy; backtracking to one digit cannot help where two
        // matched, since the second digit is then not a colon.
        for hourDigits in [2, 1] {
            let colon = from + hourDigits
            guard colon < units.count,
                (from..<colon).allSatisfy({ isDigitUnit(units[$0]) }),
                units[colon] == 0x3A || units[colon] == 0xFF1A
            else {
                continue
            }
            let end = colon + 3
            guard end <= units.count,
                isDigitUnit(units[colon + 1]),
                isDigitUnit(units[colon + 2])
            else {
                continue
            }
            if end < units.count && isDigitUnit(units[end]) {
                continue
            }
            return TimeShapeMatch(
                text: String(decoding: units[from..<end], as: UTF16.self),
                hours: String(decoding: units[from..<colon], as: UTF16.self),
                minutes: String(decoding: units[(colon + 1)..<end], as: UTF16.self)
            )
        }
        return nil
    }
}

/// A time as a writer punctuates it: 6:30, 07:05, 2：30.
///
/// Two digits after the colon and no more, which separates a time from a ratio
/// such as 16:9.
let time = TimeShape()

/// The bounds a time is written within.
let hoursInADay = 24
let minutesInAnHour = 60

/// The characters a lone 2 in front of them labels rather than counts: 2月,
/// 2日, 2号, 2楼, 2路, 2班, 2期. A named position is 二.
let labelled: Set<String> = [
    "月",
    "日",
    "号",
    "號",
    "楼",
    "樓",
    "路",
    "班",
    "期",
]

/// The units a lone 2 in front of them keeps 二 for, as the number itself
/// does: 2十 and 2百 are said as 20 and 200 are.
let smallUnits: Set<String> = ["十", "百"]

/// The mark that makes the number after it an ordinal: 第2次 is 第二次.
let ordinal = "第"

/// How many digits a year is written with, when it is a year and not a count:
/// 1998年 is spelled out, 30年 is counted.
let yearDigits = 4

/// `\d` on one UTF-16 code unit: an ASCII digit.
private func isDigitUnit(_ unit: UInt16) -> Bool {
    unit >= 0x30 && unit <= 0x39
}
