// The port of pinyinjs's src/decode/convert-options.ts (ConvertOptions and
// NumberStyle), with the option types it gathers from orthography and sandhi.

/// How a conversion is carried out and written.
///
/// Every option starts at pinyinjs's default, so `ConvertOptions()` converts
/// as `convert(dictionary, text)` does.
public struct ConvertOptions: Hashable, Sendable {
    /// Which reading standard to use.
    public var locale: ChineseLocale
    /// How tones are written.
    public var notation: ToneNotation
    /// Which tone sandhi to apply.
    public var sandhi: SandhiOptions
    /// When the 隔音符号 is written.
    public var apostrophe: ApostropheStyle
    /// Which capitals are written.
    public var capitals: CapitalStyle
    /// Whether Chinese punctuation is rewritten in the Latin script.
    public var punctuation: PunctuationStyle
    /// Whether GB/T 16159 word grouping is applied.
    public var grouping: Bool
    /// What to do with the digits in a text.
    public var numbers: NumberStyle
    /// Readings the caller asserts, over whatever the sources say.
    ///
    /// A word hint applies where the decode reads that whole word, and a
    /// positional hint applies to one character. An empty list is the same
    /// as none.
    public var readings: [ReadingHint]

    public init(
        locale: ChineseLocale = .zhCN,
        notation: ToneNotation = .marks,
        sandhi: SandhiOptions = SandhiOptions(),
        apostrophe: ApostropheStyle = .always,
        capitals: CapitalStyle = .auto,
        punctuation: PunctuationStyle = .latin,
        grouping: Bool = true,
        numbers: NumberStyle = .read,
        readings: [ReadingHint] = []
    ) {
        self.locale = locale
        self.notation = notation
        self.sandhi = sandhi
        self.apostrophe = apostrophe
        self.capitals = capitals
        self.punctuation = punctuation
        self.grouping = grouping
        self.numbers = numbers
        self.readings = readings
    }
}

/// Which tone sandhi a conversion writes.
public struct SandhiOptions: Hashable, Sendable {
    /// Whether 一 and 不 take their contextual tones, so that 不是 is
    /// `bú shì`. On by default.
    public var yiBu: Bool
    /// Whether a third tone before another third tone is written as a second.
    /// Off by default: standard orthography writes 你好 as `nǐ hǎo`.
    public var thirdTone: Bool

    public init(yiBu: Bool = true, thirdTone: Bool = false) {
        self.yiBu = yiBu
        self.thirdTone = thirdTone
    }
}

/// When the 隔音符号 (the apostrophe in `xī'ān`) is written.
public enum ApostropheStyle: String, CaseIterable, Hashable, Sendable {
    /// Wherever a syllable inside a word begins with a, o or e. The default.
    case always
    /// Only where leaving it out would read as something else.
    case standard
    case never
}

/// Which capitals are written.
public enum CapitalStyle: String, CaseIterable, Hashable, Sendable {
    /// Proper nouns, and the first word of a punctuated sentence. The default.
    case auto
    /// Proper nouns only.
    case proper
    case none
}

/// Whether Chinese punctuation is rewritten in the Latin script.
public enum PunctuationStyle: String, CaseIterable, Hashable, Sendable {
    /// Rewrite `。` as `.` and so on. The default.
    case latin
    /// Leave the punctuation as it was.
    case keep
}

/// What a conversion does with the digits in a text.
public enum NumberStyle: String, CaseIterable, Hashable, Sendable {
    /// Say them: 3个 is `sān gè`. The default.
    case read
    /// Leave every digit as it was written.
    case keep
}
