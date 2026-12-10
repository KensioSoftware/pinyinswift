// The port of pinyinjs's src/numerals/numeral-parse.ts.
//
// Taking a number apart into the pieces 汉字 are written from: a sign, a whole
// part and a fraction, plus the digit-at-a-time reading both use.

/// A value the numeral functions accept: a `String`, a `Double` or an `Int`.
///
/// A string is read as written, so it keeps digits a double would lose: "0.10"
/// is 零点一零, and a string of 20 digits can still be read in the `digits`
/// style.
public protocol NumeralValue: Sendable {
    /// The number as text, written as JavaScript's `String(value)` writes it.
    var numeralText: String { get }
}

extension String: NumeralValue {
    public var numeralText: String {
        self
    }
}

extension Double: NumeralValue {
    public var numeralText: String {
        jsNumberString(self)
    }
}

extension Int: NumeralValue {
    /// The text of the JavaScript number this would be, so an `Int` beyond
    /// 2^53 loses precision as it would there.
    public var numeralText: String {
        jsNumberString(Double(self))
    }
}

/// What a number is made of, once its sign and its point are taken off.
struct Parsed: Hashable, Sendable {
    let isNegative: Bool
    /// The digits before the point, as written.
    let whole: String
    /// The digits after it, as written, or the empty string.
    let fraction: String
}

/// The groups `numberPattern` captures.
struct NumberPatternGroups: Hashable, Sendable {
    let sign: String
    let whole: String
    let fraction: String?
}

/// `/^(?<sign>-?)(?<whole>\d+)(?:\.(?<fraction>\d+))?$/u`, matched by hand.
struct NumberPattern: Sendable {
    /// `exec(text)?.groups`.
    func groups(_ text: String) -> NumberPatternGroups? {
        let scalars = Array(text.unicodeScalars)
        var at = 0
        var sign = ""
        if scalars[js: at] == "-" {
            sign = "-"
            at += 1
        }
        let wholeStart = at
        while let scalar = scalars[js: at], isAsciiDigit(scalar) {
            at += 1
        }
        if at == wholeStart {
            return nil
        }
        let whole = String(String.UnicodeScalarView(scalars[wholeStart..<at]))
        if at == scalars.count {
            return NumberPatternGroups(sign: sign, whole: whole, fraction: nil)
        }
        guard scalars[at] == "." else {
            return nil
        }
        at += 1
        let fractionStart = at
        while let scalar = scalars[js: at], isAsciiDigit(scalar) {
            at += 1
        }
        if at == fractionStart || at != scalars.count {
            return nil
        }
        let fraction = String(String.UnicodeScalarView(scalars[fractionStart..<at]))
        return NumberPatternGroups(sign: sign, whole: whole, fraction: fraction)
    }
}

/// Anything this module will read: digits, optionally signed and pointed.
let numberPattern = NumberPattern()

/// Take a number apart, keeping the digits exactly as they were written.
///
/// A `number` is stringified first, which is why a caller who cares about
/// leading zeros should pass the string.
func parse(_ value: some NumeralValue) -> Parsed? {
    guard let found = numberPattern.groups(value.numeralText) else {
        return nil
    }
    return Parsed(
        isNegative: found.sign == "-",
        whole: found.whole,
        fraction: found.fraction ?? ""
    )
}

/// Write digits one at a time: 2019 → 二〇一九.
func digitsHanzi(_ digits: String, _ zero: String) -> String {
    let digitList = toCharacters(digitCharacters)
    return toCharacters(digits)
        .map { digit in
            digit == "0"
                ? zero : (jsNumberOfCharacter(digit).flatMap { digitList[js: $0] } ?? digit)
        }
        .joined()
}

/// `\d`: an ASCII digit.
private func isAsciiDigit(_ scalar: Unicode.Scalar) -> Bool {
    scalar >= "0" && scalar <= "9"
}

/// `Number(character)` for one code point, as an array index: the digit's
/// value, 0 for whitespace (which `Number` reads as the empty string), and
/// `nil` for the `NaN` of anything else.
private func jsNumberOfCharacter(_ character: String) -> Int? {
    guard let scalar = character.unicodeScalars.first, character.unicodeScalars.count == 1 else {
        return nil
    }
    if isAsciiDigit(scalar) {
        return Int(scalar.value - 48)
    }
    if scalar.isJavaScriptWhitespace {
        return 0
    }
    return nil
}

/// `String(number)`: JavaScript's Number::toString in radix 10.
///
/// Swift's `description` gives the same shortest round-trip digits, so only
/// the layout differs: JavaScript writes integers below 10^21 in full, and
/// switches to an exponent below 10^-6, written `1e-7` rather than `1e-07`.
private func jsNumberString(_ value: Double) -> String {
    if value.isNaN {
        return "NaN"
    }
    if value == 0 {
        return "0"
    }
    if value.isInfinite {
        return value < 0 ? "-Infinity" : "Infinity"
    }
    if value < 0 {
        return "-" + jsNumberString(-value)
    }
    let description = value.description
    var mantissa = Substring(description)
    var exponent = 0
    if let e = description.firstIndex(where: { $0 == "e" || $0 == "E" }) {
        mantissa = description[..<e]
        exponent = Int(description[description.index(after: e)...]) ?? 0
    }
    let pieces = mantissa.split(separator: ".", omittingEmptySubsequences: false)
    let integerPart = String(pieces[0])
    let fractionPart = pieces.count > 1 ? String(pieces[1]) : ""
    var digits = integerPart + fractionPart
    var n = integerPart.count + exponent
    while digits.first == "0" {
        digits.removeFirst()
        n -= 1
    }
    while digits.last == "0" {
        digits.removeLast()
    }
    let k = digits.count
    if k <= n && n <= 21 {
        return digits + String(repeating: "0", count: n - k)
    }
    if 0 < n && n <= 21 {
        return String(digits.prefix(n)) + "." + String(digits.dropFirst(n))
    }
    if -6 < n && n <= 0 {
        return "0." + String(repeating: "0", count: -n) + digits
    }
    let e = n - 1
    let sign = e < 0 ? "-" : "+"
    if k == 1 {
        return digits + "e" + sign + String(Swift.abs(e))
    }
    return String(digits.prefix(1)) + "." + String(digits.dropFirst()) + "e" + sign
        + String(Swift.abs(e))
}
