// The port of pinyinjs's src/numerals/time.ts.
//
// Saying a clock time out loud: 6:30 is 六点三十分, and the hour takes 两
// where a bare 2 takes 二.

/// The minute below which the zero is said: 6:05 is 六点零五分.
private let spokenZeroBelow: Double = 10

/// The hour that is 两 rather than 二: two o'clock is 两点.
private let liangHour: Double = 2

/// A time written out in 汉字: 6:30 is 六点三十分.
///
/// The 分 is written, since without it 六点三十 is the decimal 6.30. On the hour
/// it is left off: 六点.
func timeHanzi(_ hours: Double, _ minutes: Double, _ options: NumeralOptions) -> String? {
    var counted = options
    counted.style = .cardinal
    let hour = hours == liangHour ? "两" : numeralHanzi(hours, options: counted)
    let minute = minutes == 0 ? "" : numeralHanzi(minutes, options: counted)
    guard let hour, let minute else {
        return nil
    }
    if minute == "" {
        return "\(hour)点"
    }
    let zero = minutes < spokenZeroBelow ? "零" : ""
    return "\(hour)点\(zero)\(minute)分"
}

/// Where a written-out time breaks into words: the hour, the 点, the minutes
/// and the 分.
func timeWords(_ hanzi: String) -> [Int] {
    let parts = hanzi.unicodeScalars.split(separator: "点", omittingEmptySubsequences: false)
    let hour = parts.count > 0 ? String(parts[0]) : ""
    let rest = parts.count > 1 ? String(parts[1]) : ""
    // `replace` with a string pattern replaces the first occurrence only.
    var minuteScalars = Array(rest.unicodeScalars)
    if let fen = minuteScalars.firstIndex(of: "分") {
        minuteScalars.remove(at: fen)
    }
    let minutes = String(String.UnicodeScalarView(minuteScalars))
    return minutes == ""
        ? [hour.utf16.count, 1]
        : [hour.utf16.count, 1, minutes.utf16.count, 1]
}

/// Read a digit run as a time, where that is what it is.
///
/// `from` is a UTF-16 offset. Tried before the identifier rule, which would
/// otherwise leave the whole thing alone.
func readTime(_ text: String, _ from: Int, _ options: NumeralOptions) -> NumeralSegment? {
    guard let found = time.exec(text, from) else {
        return nil
    }
    let written = found.hours
    let minutes = found.minutes
    let hourValue = Double(written)!
    let minuteValue = Double(minutes)!
    if hourValue >= Double(hoursInADay) || minuteValue >= Double(minutesInAnHour) {
        return nil
    }
    let hanzi = timeHanzi(hourValue, minuteValue, options)
    let reading = hanzi == nil ? nil : readNumeralHanzi(hanzi!, options: options)
    guard let hanzi, let reading else {
        return nil
    }
    return NumeralSegment(
        text: found.text,
        reading: reading,
        hanzi: hanzi,
        style: .cardinal,
        words: timeWords(hanzi)
    )
}
