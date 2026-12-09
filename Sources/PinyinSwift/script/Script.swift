// The port of the locale part of pinyinjs's src/script/script.ts.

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
