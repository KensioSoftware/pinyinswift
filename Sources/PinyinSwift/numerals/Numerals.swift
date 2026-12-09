// The port of pinyinjs's src/numerals/numerals.ts.

/// How a number is said: as a quantity, or digit by digit.
///
/// 2026年 is `èr líng èr liù nián`, read one digit at a time, and 2026个 is
/// `liǎng qiān líng èr shí liù gè`, counted. Only what follows the number says
/// which, so the choice belongs to the caller.
enum NumeralStyle: String, Hashable, Sendable {
    case cardinal
    case digits
}

/// Which zero the digit style writes.
enum NumeralZero: String, Hashable, Sendable {
    case ling = "零"
    case circle = "〇"
}

/// How a number should be written and read. Extends `CardinalOptions`.
struct NumeralOptions: Hashable, Sendable {
    /// As `CardinalOptions.liang`.
    var liang: CardinalLiang?
    /// As `CardinalOptions.counts`.
    var counts: Bool?
    /// Defaults to `cardinal`.
    var style: NumeralStyle?
    /// Whether 1 is read `yāo` when the digits are read out one at a time, as
    /// in 110. Off by default.
    var yao: Bool?
    /// Which zero the digit style writes. Defaults to 〇, as dates and years do.
    var zero: NumeralZero?

    init(
        liang: CardinalLiang? = nil,
        counts: Bool? = nil,
        style: NumeralStyle? = nil,
        yao: Bool? = nil,
        zero: NumeralZero? = nil
    ) {
        self.liang = liang
        self.counts = counts
        self.style = style
        self.yao = yao
        self.zero = zero
    }
}

extension NumeralOptions {
    /// The options as the `CardinalOptions` they extend.
    fileprivate var cardinal: CardinalOptions {
        CardinalOptions(liang: liang, counts: counts)
    }
}

/// Write a number in 汉字: 12345 → 一万二千三百四十五, or 一二三四五.
///
/// `nil` for anything that is not a number, and for a `cardinal` whose whole
/// part is too large to write. The fractional part is always read digit by
/// digit: 3.14 is 三点一四.
func numeralHanzi(
    _ value: some NumeralValue, _ options: NumeralOptions = NumeralOptions()
) -> String? {
    guard let parsed = parse(value) else {
        return nil
    }
    let style = options.style ?? .cardinal
    let zero = options.zero ?? .circle

    let whole: String
    if style == .digits {
        whole = digitsHanzi(parsed.whole, zero.rawValue)
    } else {
        let quantity = Double(parsed.whole) ?? .infinity
        if !isSafeInteger(quantity) || quantity > largestCardinal {
            return nil
        }
        // A whole part with a point after it is not what counts: 2.5个 is
        // 二点五个.
        var cardinal = options.cardinal
        cardinal.counts = options.counts == true && parsed.fraction == ""
        // The checks above are the ones cardinalHanzi throws for, and the
        // whole part has no sign, so this cannot throw.
        // swiftlint:disable:next force_try
        whole = try! cardinalHanzi(quantity, cardinal)
    }

    let point = parsed.fraction == "" ? "" : "点\(digitsHanzi(parsed.fraction, "零"))"
    return "\(parsed.isNegative ? "负" : "")\(whole)\(point)"
}

/// Read written numeral 汉字 as syllables.
///
/// `nil` where the text holds anything that is not a numeral character.
func readNumeralHanzi(_ hanzi: String, _ options: NumeralOptions = NumeralOptions()) -> [Syllable]?
{
    let isYao = options.yao ?? false
    var syllables: [Syllable] = []

    for character in toCharacters(hanzi) {
        let syllable = isYao && character == "一" ? yaoSyllable() : numeralSyllable(character)
        guard let syllable else {
            return nil
        }
        syllables.append(syllable)
    }
    return syllables
}

/// Read a number as syllables: 2019 as `èr líng yī jiǔ`, or as a quantity.
///
/// The readings are underlying, as the dictionary's are, so a caller runs the
/// sandhi pass over the result.
func readNumeral(
    _ value: some NumeralValue, _ options: NumeralOptions = NumeralOptions()
) -> [Syllable]? {
    let hanzi = numeralHanzi(value, options)
    return hanzi == nil ? nil : readNumeralHanzi(hanzi!, options)
}

/// Write a percentage the way it is said: 95% → 百分之九十五.
func percentHanzi(
    _ value: some NumeralValue, _ options: NumeralOptions = NumeralOptions()
) -> String? {
    // 百分之二 counts hundredths, so the 两 of 两个 has nothing to attach to.
    var settings = options
    settings.counts = false
    let written = numeralHanzi(value, settings)
    return written == nil ? nil : "百分之\(written!)"
}

/// Write a fraction the way it is said: 3/4 → 四分之三.
func fractionHanzi(
    _ numerator: some NumeralValue,
    _ denominator: some NumeralValue,
    _ options: NumeralOptions = NumeralOptions()
) -> String? {
    var parts = options
    parts.counts = false
    let top = numeralHanzi(numerator, parts)
    let bottom = numeralHanzi(denominator, parts)
    return top == nil || bottom == nil ? nil : "\(bottom!)分之\(top!)"
}

/// `Number.isSafeInteger`.
private func isSafeInteger(_ value: Double) -> Bool {
    value.isFinite && value.rounded(.towardZero) == value
        && Swift.abs(value) <= 9_007_199_254_740_991
}
