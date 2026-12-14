// The port of pinyinjs's src/numerals/rough-pair.ts.

/// The digits from one to nine in order, which is what makes two of them
/// neighbours.
let orderedDigits: [String] = toCharacters(digitCharacters).jsSlice(1)

/// Whether two digits give a rough number: 三四, 七八, 两三, and 三五.
///
/// 一两 is left out. It is also a 两 of silver or of tea.
func isRoughPair(_ first: String, _ second: String) -> Bool {
    if first == "三" && second == "五" {
        return true
    }
    if (first == "两" || first == "兩") && second == "三" {
        return true
    }
    guard let at = orderedDigits.firstIndex(of: first) else {
        return false
    }
    return orderedDigits.firstIndex(of: second) == at + 1
}
