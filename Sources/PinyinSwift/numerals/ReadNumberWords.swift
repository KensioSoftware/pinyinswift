// The port of pinyinjs's src/numerals/read-number-words.ts.

/// The lengths of the words a read number is written in, or nil where it is
/// written as one word.
///
/// For the numerals module, which reads 356 as 三百五十六 and 12.5% as
/// 百分之十二点五 and has no decode to cut them. A percentage is 百, 分 and 之
/// and then its number, and a decimal is its whole number, 点 and one word a
/// digit.
func readNumberWords(_ hanzi: String) -> [Int]? {
    var lengths: [Int] = []
    var rest = toCharacters(hanzi)
    if rest.first == "负" || rest.first == "負" {
        lengths.append(1)
        rest = rest.jsSlice(1)
    }
    if rest.jsSlice(0, 3).joined() == "百分之" {
        lengths += [1, 1, 1]
        rest = rest.jsSlice(3)
    }
    let point = rest.firstIndex(of: "点")
    let whole = point.map { rest.jsSlice(0, $0) } ?? rest
    let counted =
        whole.count == 1 ? [NumberPart(length: 1, isHyphenated: false)] : countedParts(whole)
    guard let counted, !counted.contains(where: \.isHyphenated) else {
        return nil
    }
    lengths += counted.map(\.length)
    if let point {
        lengths += rest.jsSlice(point).map { _ in 1 }
    }
    return lengths.count > 1 ? lengths : nil
}
