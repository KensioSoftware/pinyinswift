// The port of pinyinjs's src/decode/dominant-readings.ts.
//
// The function words a pair nobody counted may not read their rare way, and
// the side of the pair each has to stand on.

/// Which character of a pair a function word has to be for the rule to take
/// the pair.
///
/// The other side is where the compounds with a sense of their own sit: 都护
/// and 间日 open with the rare reading, 停更 and 淹没 close with it. 的 and 着
/// have no such side.
enum Side: String, Sendable {
    case first
    case second
    case either
}

/// A function word's side of a pair, and the readings a pair nobody counted
/// may not give it there.
struct RareReading: Sendable {
    let side: Side
    let readings: [Syllable]
}

/// Read one syllable of `rareReadings`, trapping if it is malformed.
private func readingOf(_ text: String) -> Syllable {
    guard let syllable = readSyllable(text) else {
        preconditionFailure("not a syllable: \(text)")
    }
    return syllable
}

/// The function words, and their rare readings.
///
/// kHanyuPinlu counts each usual reading at thirty times the rare one or more,
/// and a page of example sentences met each rare reading through a pair:
///
/// | Character | Usual reading | Rare reading | Pair |
/// | --------- | ------------- | ------------ | ---- |
/// | 的        | de (75,596)   | dì (157)     | 破的 |
/// | 着        | zhe (10,643)  | zhuó (125)   | 着笔 |
/// | 给        | gěi (2,860)   | jǐ (80)      | 家给 |
/// | 更        | gèng (1,405)  | gēng (27)    | 更香 |
/// | 都        | dōu (5,680)   | dū (93)      | 上都 |
/// | 没        | méi (5,589)   | mò (44)      | 没过 |
/// | 间        | jiān (2,080)  | jiàn (15)    | 有间 |
/// | 赚        | zhuàn (25)    | zuàn (none)  | 赚得 |
///
/// 着 keeps `zháo`, which 睡不着 needs. Both scripts, since a 繁體 pair is a key
/// of its own.
let rareReadings: [String: RareReading] = {
    let table: [(String, Side, [String])] = [
        ("的", .either, ["di4", "di2"]),
        ("着", .either, ["zhuo2", "zhao1"]),
        ("著", .either, ["zhuo2", "zhao1"]),
        ("给", .second, ["ji3"]),
        ("給", .second, ["ji3"]),
        ("更", .first, ["geng1"]),
        ("都", .second, ["du1"]),
        ("没", .first, ["mo4"]),
        ("沒", .first, ["mo4"]),
        ("间", .second, ["jian4"]),
        ("間", .second, ["jian4"]),
        ("赚", .first, ["zuan4"]),
        ("賺", .first, ["zuan4"]),
    ]
    var map: [String: RareReading] = [:]
    for (character, side, readings) in table {
        map[character] = RareReading(side: side, readings: readings.map { readingOf($0) })
    }
    return map
}()

/// Whether the character at an index of a pair stands on a side.
func isOnSide(_ side: Side, _ index: Int) -> Bool {
    side == .either || (side == .first) == (index == 0)
}
