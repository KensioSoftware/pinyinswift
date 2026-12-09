// The port of pinyinjs's src/script/script.ts.

/// A Chinese script: `Hans` for 简体 or `Hant` for 繁體.
///
/// Named for the ISO 15924 codes. Which script a text is written in is
/// independent of which reading standard applies to it: mainland editions of
/// classical texts are written in `Hant` and read with `zh-CN` readings.
public enum Script: String, CaseIterable, Hashable, Sendable {
    case hans = "Hans"
    case hant = "Hant"
}

/// The reading standard a conversion follows.
///
/// pinyinjs calls this `Locale`. It is renamed here so that it does not
/// shadow Foundation's `Locale`.
public enum ChineseLocale: String, CaseIterable, Hashable, Sendable {
    /// 普通话, the mainland standard. The default.
    case zhCN = "zh-CN"
    /// 國語, the Taiwan standard.
    case zhTW = "zh-TW"
}

/// The reading standard assumed when the caller does not name one.
public let defaultLocale = ChineseLocale.zhCN

/// The script a text is written in, where its characters settle the question.
///
/// Counts the characters written only in 简体 against those written only in
/// 繁體. Returns `nil` for a tie, which is the common case: most characters
/// are the same in both scripts. Treat `nil` as "either".
public func detectScript(
    _ text: String, _ hansOnly: ScriptCharacters, _ hantOnly: ScriptCharacters
) -> Script? {
    var hans = 0
    var hant = 0
    for scalar in text.unicodeScalars {
        if hansOnly.contains(scalar) {
            hans += 1
        } else if hantOnly.contains(scalar) {
            hant += 1
        }
    }
    if hans == hant {
        return nil
    }
    return hans > hant ? .hans : .hant
}
