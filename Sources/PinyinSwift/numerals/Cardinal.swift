// The port of pinyinjs's src/numerals/cardinal.ts.

/// Where a lone 2 multiplying 千, 万 or 亿 is written 两 rather than 二.
public enum CardinalLiang: String, CaseIterable, Hashable, Sendable {
    /// 2,000 是两千, 12,000 是一万两千, 22,000 是两万两千. The default.
    case always
    /// 两 only where the 2 opens the number, so 12,000 是一万二千.
    case leading
    /// 二 throughout.
    case never
}

/// How a cardinal is written where the language offers a choice.
public struct CardinalOptions: Hashable, Sendable {
    /// Where a lone 2 multiplying 千, 万 or 亿 is written 两. Defaults to
    /// `always`. It never touches a 2 that is not a multiplier of a big unit:
    /// 12 is 十二, 20 is 二十, 200 is 二百 and 120,000 is 十二万.
    public var liang: CardinalLiang
    /// Whether the number stands immediately in front of something it counts,
    /// which makes a lone 2 两: 两个西瓜. Off by default; `liang: .never`
    /// still overrides it.
    public var counts: Bool

    public init(liang: CardinalLiang = .always, counts: Bool = false) {
        self.liang = liang
        self.counts = counts
    }
}

/// What `cardinalHanzi` throws for a value it cannot write, as pinyinjs throws
/// a `RangeError`.
public struct CardinalRangeError: Error, Hashable, Sendable {
    /// What was wrong with the value, as pinyinjs words it.
    public let message: String
}

/// The places inside one group of four digits, largest first.
private let places: [String] = ["千", "百", "十", ""]

/// The group separators, in the order the groups come off the number.
private let groupUnits: [String] = ["", "万", "亿", "万亿"]

/// How many digits one group holds. Chinese numbers are grouped by 万.
private let groupDigits = 4

/// The largest number this can write, being four groups of four digits.
///
/// `10 ** 16 - 1` in JavaScript, a double that rounds to 10^16.
public let largestCardinal: Double = 1e16 - 1

/// The digit characters, indexable by value.
private let digitList: [String] = toCharacters(digitCharacters)

/// How a group of four digits is written.
private struct GroupOptions {
    /// Whether this is the highest group, where a leading 十 drops its 一.
    let isLeading: Bool
    let liang: CardinalLiang
}

/// Whether a lone 2 opening this group takes 两.
private func isLiang(_ liang: CardinalLiang, _ isLeading: Bool) -> Bool {
    liang == .always || (liang == .leading && isLeading)
}

/// The character a digit takes in a place: 两 before a 千, 二 otherwise.
private func digitAt(
    _ value: Int,
    _ place: String,
    _ isFirst: Bool,
    _ options: GroupOptions
) -> String {
    value == 2 && place == "千" && isLiang(options.liang, options.isLeading && isFirst)
        ? "两"
        : (digitList[js: value] ?? "")
}

/// Write one group of at most four digits: 2345 as 二千三百四十五.
///
/// Empty for a group that is all zeros. A run of zeros inside the group becomes
/// one 零, and only where a non-zero digit follows it.
private func writeGroup(_ group: Int, _ options: GroupOptions) -> String {
    let text = String(group)
    let digits = toCharacters(
        String(repeating: "0", count: Swift.max(groupDigits - text.utf16.count, 0)) + text
    )
    var written = ""
    var isPending = false

    for (at, digit) in digits.enumerated() {
        let value = Int(digit)!
        if value == 0 {
            isPending = written != ""
            continue
        }
        let place = places[js: at] ?? ""
        if isPending {
            written += "零"
            isPending = false
        }
        // 十五 rather than 一十五: the 一 drops only from a bare leading 十.
        let isBareTen = value == 1 && place == "十" && written == "" && options.isLeading
        written +=
            isBareTen
            ? place
            : digitAt(value, place, written == "", options) + place
    }

    return written
}

/// Whether a number is a safe integer, as `Number.isSafeInteger` decides.
private func isSafeInteger(_ value: Double) -> Bool {
    value.isFinite && value.rounded(.towardZero) == value
        && Swift.abs(value) <= 9_007_199_254_740_991
}

/// Write a non-negative integer as a cardinal: 12345 → 一万二千三百四十五.
///
/// A 零 goes where a place is skipped inside the spoken number (一千零五) and
/// not where the number simply ends (一千五百), and likewise between groups:
/// 25,000 is 两万五千 and 20,050 is 两万零五十.
///
/// Throws `CardinalRangeError` for a negative, a fraction, or anything above
/// 10^16.
public func cardinalHanzi(
    _ value: Double, options: CardinalOptions = CardinalOptions()
) throws(CardinalRangeError) -> String {
    if !isSafeInteger(value) || value < 0 || value > largestCardinal {
        throw CardinalRangeError(message: "not a writable whole number: \(value.numeralText)")
    }
    if value == 0 {
        return "零"
    }
    let liang = options.liang
    let counts = options.counts
    // A lone 2 counting something is 两 and nothing else: 两个西瓜.
    if value == 2 && counts && isLiang(liang, true) {
        return "两"
    }

    var groups: [Int] = []
    var rest = Int(value)
    while rest > 0 {
        groups.append(rest % 10_000)
        rest /= 10_000
    }

    var written = ""
    for (at, group) in groups.enumerated() {
        if group == 0 {
            continue
        }
        let unit = groupUnits[js: at] ?? ""
        let body = writeGroup(group, GroupOptions(isLeading: at == groups.count - 1, liang: liang))
        // The group immediately below decides whether a 零 is spoken between
        // them: it is needed unless that group fills its own 千 place.
        let below = groups[js: at - 1] ?? 0
        let gap = written != "" && below < 1000 ? "零" : ""
        let isLeading = at == groups.count - 1
        let lone = body == "二" && unit != "" && isLiang(liang, isLeading) ? "两" : body
        written = lone + unit + gap + written
    }

    return written
}
