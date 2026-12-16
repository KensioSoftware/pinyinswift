// The port of pinyinjs's src/numerals/text.ts.

/// Split a stretch of non-Han text into what is read and what is not.
///
/// `context` is the Han either side of this stretch: 年 makes 1998 a year, 个
/// makes 3 a count and also makes 2 两. Where nothing decides, the number is
/// counted. Text that is not a number is returned unread, so the segments
/// always concatenate back to the input.
func readNumbersIn(
    _ text: String,
    _ context: NumeralContext,
    _ options: NumeralOptions = NumeralOptions()
) -> [NumeralSegment] {
    let following = context.following
    let preceding = context.preceding
    let units = Array(text.utf16)
    var segments: [NumeralSegment] = []
    var at = 0

    for match in numberShape.matches(in: text) {
        let digits = match.text
        let from = match.index
        // The minutes of a time the hour already took.
        if from < at {
            continue
        }
        if let time = readTime(text, from, options) {
            if from > at {
                segments.append(unread(text.utf16Slice(at, from)))
            }
            segments.append(time)
            at = from + time.text.utf16.count
            continue
        }
        let after = codeUnit(units, from + digits.utf16.count)
        if identifier.contains(after) || identifier.contains(codeUnit(units, from - 1)) {
            continue
        }
        let isPercent = percent.contains(after)
        // What decides the style is whatever comes next: the sign if there is
        // one, otherwise the first character of the following Han.
        let style = styleFor(digits, isPercent ? "" : following)
        let before = from == 0 ? preceding : codeUnit(units, from - 1)
        let isCounting = isInFrontOfCount(before, after, following)
        guard var read = readNumber(digits, isPercent, style, isCounting, options) else {
            continue
        }
        if from > at {
            segments.append(unread(text.utf16Slice(at, from)))
        }
        if isPercent {
            read.text = digits + after
        }
        segments.append(read)
        at = from + digits.utf16.count + (isPercent ? after.utf16.count : 0)
    }

    if at < units.count {
        segments.append(unread(text.utf16Slice(at)))
    }
    return segments
}

/// The preceding 汉字 and the syllable it was read as.
struct NumeralPreceding: Hashable, Sendable {
    let character: String
    let syllable: Syllable
}

/// The 汉字 either side of a number, for the sandhi that reads them.
///
/// 1月 and 1号 are January and the first, where 1个 is a count. 10月1日 needs
/// the 月 before the 1 as well, and 第1次 the 第.
struct NumeralSurroundings: Hashable, Sendable {
    let preceding: NumeralPreceding?
    let followingCharacter: String?

    init(preceding: NumeralPreceding? = nil, followingCharacter: String? = nil) {
        self.preceding = preceding
        self.followingCharacter = followingCharacter
    }
}

/// A number as it is said, with the sandhi a counted quantity takes.
///
/// A number read digit by digit takes no sandhi, and in a counted one the
/// sandhi stops at the 点. `following` is the syllable after the number, which
/// a closing 一 assimilates to; `around` gives the 汉字 either side.
func saidNumeral(
    _ segment: NumeralSegment,
    _ following: Syllable?,
    _ sandhi: SandhiOptions?,
    _ around: NumeralSurroundings = NumeralSurroundings()
) -> [Syllable] {
    let reading = segment.reading ?? []
    if segment.style == .digits {
        return reading
    }
    let held = toCharacters(segment.hanzi ?? "")
    let point = held.firstIndex(of: "点") ?? -1
    let quantity = point == -1 ? reading.count : point
    let preceding = around.preceding
    let leading: [Syllable] = preceding == nil ? [] : [preceding!.syllable]
    let trailing: [Syllable] = following == nil ? [] : [following!]
    let characters: [String?] =
        (preceding == nil ? [] : [preceding!.character])
        + (held.count == reading.count
            ? held.jsSlice(0, quantity).map { Optional($0) }
            : [String?](repeating: nil, count: quantity))
        + (following == nil ? [] : [around.followingCharacter])
    let said = applySandhi(
        leading + reading.jsSlice(0, quantity) + trailing,
        sandhi ?? SandhiOptions(yiBu: true),
        nil,
        characters
    )
    return said.jsSlice(leading.count, leading.count + quantity) + reading.jsSlice(quantity)
}

/// `text[index] ?? ""`: one UTF-16 code unit as a string. A lone surrogate
/// becomes U+FFFD, which matches nothing it is compared with here.
private func codeUnit(_ units: [UInt16], _ index: Int) -> String {
    guard let unit = units[js: index] else {
        return ""
    }
    return String(decoding: [unit], as: UTF16.self)
}
