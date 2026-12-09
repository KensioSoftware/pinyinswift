// The port of pinyinjs's src/syllable/syllable.ts and syllable-parts.ts.

/// A Mandarin syllable, taken apart into its phonological parts.
///
/// The initial and final are the underlying forms, so 就 is j + iou and 军 is
/// j + ün. ``writeSyllable(_:notation:)`` rebuilds the spelling.
public struct Syllable: Hashable, Sendable {
    public var initial: Initial
    public var final: Final

    /// The tone, or `nil` when the source wrote no tone.
    ///
    /// `nil` differs from the neutral tone. `de` in 我的 is neutral, and the
    /// `bei` in a typed `beijing` has no tone written.
    public var tone: Tone?

    /// Whether the syllable carries the r suffix of 儿化, as 玩儿 wánr does.
    ///
    /// 女儿 nǚ'ér is two syllables, and its 儿 keeps a syllable of its own.
    public var erhua: Bool

    /// The tone a neutral syllable has when it is not reduced. 快乐 kuàile
    /// has a neutral 乐, which is lè in the fourth tone.
    ///
    /// Pinyin never writes it. Gwoyeu Romatzyh needs it, because GR writes the
    /// neutral tone as a dot before the syllable's original tonal spelling.
    public var originalTone: Tone?

    public init(
        initial: Initial,
        final: Final,
        tone: Tone?,
        erhua: Bool = false,
        originalTone: Tone? = nil
    ) {
        self.initial = initial
        self.final = final
        self.tone = tone
        self.erhua = erhua
        self.originalTone = originalTone
    }
}

/// How a syllable's tone is written.
public enum ToneNotation: String, CaseIterable, Hashable, Sendable {
    /// Diacritics, as in `jiù`.
    case marks
    /// A digit after the syllable, as in `jiu4`.
    case numbers
    /// A raised digit after the syllable, as in `jiu⁴`.
    case superscript
    /// No tone, as in `jiu`.
    case plain = "none"
}

/// Replace the ways ü gets typed with the letter.
///
/// `v` is the common input convention, and `u:` is the one CC-CEDICT uses.
public func normaliseUmlaut(_ text: String) -> String {
    text.jsReplacingAll("u:", with: "ü")
        .jsReplacingAll("v", with: "ü")
        .jsReplacingAll("V", with: "Ü")
}

/// Split a written syllable into its initial and the final's spelling.
///
/// With no initial that leaves something after it, the whole syllable is the
/// final. That reading recovers the syllabic nasals n and ng.
private func splitOnInitial(_ spelling: String) -> (Initial, String) {
    let length = spelling.utf16.count
    for initial in Initial.longestFirst
    where spelling.jsHasPrefix(initial.rawValue) && length > initial.rawValue.utf16.count {
        return (initial, spelling.utf16Slice(initial.rawValue.utf16.count))
    }
    return (.zero, spelling)
}

/// The underlying final a written final stands for after an initial.
private func readFinal(_ initial: Initial, _ spelling: String) -> Final? {
    if initial == .zero {
        if let final = zeroInitialFinals[spelling] {
            return final
        }
        guard let final = Final(rawValue: spelling), standaloneFinals.contains(final) else {
            return nil
        }
        return final
    }

    // Only u, ue, uan and un are read differently after j, q and x. Anything
    // else they take, such as the iu of jiu, abbreviates as usual.
    if initial.isPalatal, let final = palatalFinals[spelling] {
        return final
    }
    if let final = abbreviatedFinals[spelling] {
        return final
    }
    guard let final = Final(rawValue: spelling) else {
        return nil
    }
    // er only stands as a syllable of its own, so ger is 歌儿 gēr, the
    // syllable gē with an r suffix.
    if final == .er {
        return nil
    }
    // Refuse underlying forms where the orthography writes something else, so
    // that jiou and jü do not pass for jiu and ju.
    if afterInitialSpellings[final] != nil {
        return nil
    }
    if initial.isPalatal && spelling.jsHasPrefix("ü") {
        return nil
    }
    return final
}

/// Split a toneless spelling into its initial and final.
///
/// When the split fails, the whole spelling is tried as a final on its own.
/// That recovers ng, which the split reads as n followed by a stray g.
func readParts(_ spelling: String) -> (Initial, Final)? {
    let (initial, finalSpelling) = splitOnInitial(spelling)
    if let final = readFinal(initial, finalSpelling) {
        return (initial, final)
    }
    if initial != .zero, let standalone = readFinal(.zero, spelling) {
        return (.zero, standalone)
    }
    return nil
}

/// Read a written syllable into its phonological parts.
///
/// Accepts tone marks (`jiù`), tone numbers (`jiu4`, with 0 or 5 for the
/// neutral tone) and raised tone numbers (`jiu⁴`), the `v` and `u:` spellings
/// of ü, and the r suffix of 儿化. Returns `nil` for anything that is not a
/// well-formed Mandarin syllable, and for a syllable that writes its tone both
/// ways, such as `jiù4`.
public func readSyllable(_ text: String) -> Syllable? {
    let trimmed = normaliseSuperscript(normaliseUmlaut(text.jsTrimmed).nfc)
    if trimmed.isEmpty {
        return nil
    }

    // /^(.*?)([0-5])$/u: a final tone digit, after a body with no line
    // terminator in it.
    var body = trimmed
    var numberedTone: Tone?
    let scalars = trimmed.unicodeScalars
    if let last = scalars.last, ("0"..."5").contains(last),
        !scalars.dropLast().contains(where: \.isJavaScriptLineTerminator)
    {
        body = String(scalars.dropLast())
        numberedTone = Tone(notation: Int(last.value - 0x30))
    }

    let markedTone = toneFromMarks(body)
    if numberedTone != nil && markedTone != nil {
        // Mixed notation such as jiù4 is more likely a mistake than an intent.
        return nil
    }

    let spelling = stripToneMarks(body).lowercased()
    let tone = numberedTone ?? markedTone

    if let (initial, final) = readParts(spelling) {
        return Syllable(initial: initial, final: final, tone: tone)
    }

    // 儿化: wánr is wán with an r suffix. This is tried only after the whole
    // spelling fails, so that ér and èr keep their own reading.
    if spelling.jsHasSuffix("r"),
        let (initial, final) = readParts(spelling.utf16Slice(0, spelling.utf16.count - 1))
    {
        return Syllable(initial: initial, final: final, tone: tone, erhua: true)
    }

    return nil
}

/// Whether a string is a well-formed Mandarin syllable.
public func isSyllable(_ text: String) -> Bool {
    readSyllable(text) != nil
}

/// Spell a syllable without its tone.
public func writeSyllableSpelling(_ syllable: Syllable) -> String {
    let suffix = syllable.erhua ? "r" : ""
    let initial = syllable.initial
    let final = syllable.final
    if initial == .zero {
        return (zeroInitialSpellings[final] ?? final.rawValue) + suffix
    }
    if initial.isPalatal && final.rawValue.jsHasPrefix("ü") {
        return initial.rawValue + "u" + final.rawValue.utf16Slice(1) + suffix
    }
    return initial.rawValue + (afterInitialSpellings[final] ?? final.rawValue) + suffix
}

/// Spell a syllable, writing its tone in a notation.
///
/// A syllable with no tone is written without one in every notation.
public func writeSyllable(_ syllable: Syllable, notation: ToneNotation = .marks) -> String {
    let spelling = writeSyllableSpelling(syllable)
    switch notation {
    case .marks:
        return applyToneMark(spelling, syllable.tone)
    case .numbers:
        return syllable.tone.map { spelling + String($0.rawValue) } ?? spelling
    case .superscript:
        return syllable.tone.map { spelling + superscriptTones[$0]! } ?? spelling
    case .plain:
        return spelling
    }
}
