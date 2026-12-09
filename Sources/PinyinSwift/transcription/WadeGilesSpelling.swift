// The port of pinyinjs's src/transcription/wade-giles-spelling.ts.

/// How an initial is spelled in front of a given final.
private func initialSpelling(_ initial: Initial, _ final: Final) -> String {
    let sibilant = final == .i ? wadeGilesSibilantSpellings[initial] : nil
    return sibilant ?? wadeGilesInitialSpellings[initial] ?? ""
}

/// How a final is spelled after a given initial.
private func finalSpelling(_ initial: Initial, _ final: Final) -> String {
    if initial == .zero {
        return wadeGilesZeroInitialSpellings[final]!
    }
    if final == .i {
        if wadeGilesRetroflexInitials.contains(initial) {
            return "ih"
        }
        if wadeGilesSibilantInitials.contains(initial) {
            return "ŭ"
        }
    }
    if final == .e && wadeGilesOForEInitials.contains(initial) {
        return "o"
    }
    if final == .uo && wadeGilesOForUoInitials.contains(initial) {
        return "o"
    }
    if final == .uei && wadeGilesUeiInitials.contains(initial) {
        return "uei"
    }
    return wadeGilesFinalSpellings[final]!
}

/// The 儿化 suffix, which Wade-Giles hangs off the syllable: 花儿 huār is
/// `hua¹-'rh`.
///
/// The suffix is the reduced `'rh`, where 兒 as a syllable of its own is
/// `êrh`. The tone digit goes on the syllable, in front of the suffix.
let wadeGilesErhuaSuffix = "-\(wadeGilesApostrophe)rh"

/// How a Wade-Giles syllable writes its tone.
public struct WadeGilesOptions: Hashable, Sendable {
    /// How the tone is written: a raised digit after the syllable (the
    /// default), the same digit on the line, or not at all.
    public var tones: WadeGilesTones

    public init(tones: WadeGilesTones = .superscript) {
        self.tones = tones
    }
}

/// The ways Wade-Giles writes a syllable's tone.
public enum WadeGilesTones: String, CaseIterable, Hashable, Sendable {
    /// A raised digit, as in `chiu⁴`.
    case superscript
    /// A digit on the line, as in `chiu4`.
    case numbers
    /// No tone, as in `chiu`.
    case plain = "none"
}

/// Spell a syllable in Wade-Giles without its tone.
public func writeWadeGilesSpelling(_ syllable: Syllable) -> String {
    let initial = syllable.initial
    let final = syllable.final
    let suffix = syllable.erhua ? wadeGilesErhuaSuffix : ""
    return "\(initialSpelling(initial, final))\(finalSpelling(initial, final))\(suffix)"
}

/// Write a syllable in Wade-Giles: 就 jiù becomes `chiu⁴`.
///
/// An unwritten tone stays unwritten. The digit goes in front of the 儿化
/// suffix: 玩儿 wánr is `wan²-'rh`.
public func writeWadeGiles(
    _ syllable: Syllable,
    options: WadeGilesOptions = WadeGilesOptions()
) -> String {
    let spelling = writeWadeGilesSpelling(syllable)
    guard let tone = syllable.tone, options.tones != .plain else {
        return spelling
    }
    let digit = options.tones == .numbers ? String(tone.rawValue) : (superscriptTones[tone] ?? "")
    return spelling.jsHasSuffix(wadeGilesErhuaSuffix)
        ? "\(spelling.utf16Slice(0, spelling.utf16.count - wadeGilesErhuaSuffix.utf16.count))"
            + "\(digit)\(wadeGilesErhuaSuffix)"
        : "\(spelling)\(digit)"
}

/// Write a word in Wade-Giles, hyphenating between its syllables.
///
/// The hyphen is Wade's own convention. `Tse-tung` written solid could be read
/// as two syllables or as three.
public func writeWadeGilesWord(
    _ syllables: [Syllable],
    options: WadeGilesOptions = WadeGilesOptions()
) -> String {
    syllables.map { writeWadeGiles($0, options: options) }.joined(separator: "-")
}
