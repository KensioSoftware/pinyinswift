// The port of pinyinjs's src/tone/tone.ts.

/// A Mandarin tone, numbered as numeric pinyin writes it.
///
/// Tones 1 to 4 are the contour tones. Tone 5 is the neutral tone (轻声).
public enum Tone: Int, CaseIterable, Hashable, Sendable {
    case first = 1
    case second = 2
    case third = 3
    case fourth = 4
    case neutral = 5

    /// Read a tone number in either common convention.
    ///
    /// Both 0 and 5 stand for the neutral tone. Returns `nil` for any other
    /// number outside 1 to 4.
    public init?(notation value: Int) {
        if value == 0 {
            self = .neutral
        } else {
            self.init(rawValue: value)
        }
    }
}
