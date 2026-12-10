// The port of pinyinjs's src/numerals/read-numeral.ts.
//
// Reading one run of digits into 汉字, a segment at a time. Text.swift walks
// the text and calls these.

/// One stretch of text that was never Han, read or left as it was.
struct NumeralSegment: Hashable, Sendable {
    /// The characters this covers, exactly as they were written.
    var text: String
    /// How it is said, where it was read as a number.
    var reading: [Syllable]?
    /// The 汉字 the number would be written with, where it was read.
    var hanzi: String?
    /// How it was read, which decides whether sandhi applies to it.
    var style: NumeralStyle?
    /// Where the words break, as a syllable count each. A time is three or
    /// four words (6:30 is `liù diǎn sānshí fēn`) and a decimal is a counted
    /// part and then a digit at a time (75.5 is `qīshíwǔ diǎn wǔ`).
    var words: [Int]?

    init(
        text: String,
        reading: [Syllable]?,
        hanzi: String?,
        style: NumeralStyle?,
        words: [Int]? = nil
    ) {
        self.text = text
        self.reading = reading
        self.hanzi = hanzi
        self.style = style
        self.words = words
    }
}

/// Whether a number is read out digit by digit rather than counted.
///
/// A four-digit number in front of 年 is a year, and a year is spelled out.
/// Everything else is counted.
func styleFor(_ digits: String, _ following: String) -> NumeralStyle {
    following == "年" && digits.utf16.count == yearDigits ? .digits : .cardinal
}

/// The Han either side of a stretch that was never Han.
struct NumeralContext: Hashable, Sendable {
    /// The first character of the Han that follows, or the empty string.
    let following: String
    /// The last character of the Han before it, or the empty string.
    let preceding: String
}

/// Whether a number is standing in front of something it counts.
///
/// `before` and `after` are the characters the digit run sits between, and a
/// digit run with anything but Han after it is not in front of a 量词.
func isInFrontOfCount(_ before: String, _ after: String, _ following: String) -> Bool {
    after == ""
        && following != ""
        && !labelled.contains(following)
        && !smallUnits.contains(following)
        && before != ordinal
}

/// Where a decimal breaks into words, or `nil` where it is not one.
///
/// The counted part is one word, and everything from the 点 onwards stands
/// alone: 3.14 is `sān diǎn yī sì`.
func decimalWords(_ hanzi: String) -> [Int]? {
    let characters = toCharacters(hanzi)
    guard let point = characters.firstIndex(of: "点") else {
        return nil
    }
    return [point] + characters.jsSlice(point).map { _ in 1 }
}

/// Read one number, with the sign that may follow it.
func readNumber(
    _ digits: String,
    _ isPercent: Bool,
    _ style: NumeralStyle,
    _ isCounting: Bool,
    _ options: NumeralOptions
) -> NumeralSegment? {
    // A writer's thousands separators are not part of the number.
    let value = digits.jsReplacingAll(",", with: "")
    var settings = options
    settings.style = style
    settings.counts = isCounting
    let hanzi =
        isPercent ? percentHanzi(value, options: settings) : numeralHanzi(value, options: settings)
    let reading = hanzi == nil ? nil : readNumeralHanzi(hanzi!, options: settings)
    guard let hanzi, let reading else {
        return nil
    }
    // Digits read out one at a time are not a word at all.
    let words = style == .digits ? nil : decimalWords(hanzi)
    return NumeralSegment(text: digits, reading: reading, hanzi: hanzi, style: style, words: words)
}

/// A stretch that stays exactly as it was written.
func unread(_ text: String) -> NumeralSegment {
    NumeralSegment(text: text, reading: nil, hanzi: nil, style: nil)
}
