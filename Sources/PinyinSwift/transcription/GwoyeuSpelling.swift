// The port of pinyinjs's src/transcription/gwoyeu-spelling.ts.

/// The dot written in front of a neutral-tone syllable.
let neutralMark = "."

/// How a final is spelled after a given initial.
private func rimeSpelling(_ initial: Initial, _ final: Final) -> String {
    final == .i && gwoyeuEmptyRhymeInitials.contains(initial)
        ? "y"
        : gwoyeuFinalSpellings[final]!
}

/// The basic form of a syllable: the spelling every tonal rule starts from.
private func basicForm(_ syllable: Syllable) -> String {
    let spelt = gwoyeuInitialSpellings[syllable.initial] ?? ""
    return "\(spelt)\(rimeSpelling(syllable.initial, syllable.final))"
}

/// Spell a syllable in one of the four contour tones.
func toneForm(_ syllable: Syllable, _ tone: Tone) -> String {
    tonalForm(basicForm(syllable), syllable.initial, tone)
}

/// The basic rhotacised form of a syllable: the spelling before the `-l`.
private func rhotacisedForm(_ syllable: Syllable) -> String {
    let rime =
        syllable.final == .i && gwoyeuEmptyRhymeInitials.contains(syllable.initial)
        ? rhotacisedEmptyRhyme
        : rhotacisedRimes[syllable.final]!
    return "\(gwoyeuInitialSpellings[syllable.initial] ?? "")\(rime)"
}

/// Whether a rhotacised rime spells its fourth tone rather than doubling the
/// l: `aul` becomes `awl` and `angl` becomes `anql`, where `nal` becomes
/// `nall`.
private func isOwnFourthTone(_ final: Final, _ rime: String) -> Bool {
    if final == .e || rime.jsHasSuffix("ng") {
        return true
    }
    let length = rime.utf16.count
    let before = rime.utf16Slice(length - 2, length - 1)
    return length >= 2 && rime.jsHasSuffix("u") && ["a", "e", "i", "o", "u"].contains(before)
}

/// Spell a rhotacised syllable in one of the four contour tones.
func rhotacisedTone(_ syllable: Syllable, _ tone: Tone) -> String {
    let basic = rhotacisedForm(syllable)
    if tone == .fourth {
        let spelt =
            isOwnFourthTone(syllable.final, basic)
            ? "\(fourthTone(basic))\(gwoyeuErhuaSuffix)"
            : "\(basic)\(gwoyeuErhuaSuffix)\(gwoyeuErhuaSuffix)"
        return syllable.initial == .zero ? zeroInitial(spelt, basic) : spelt
    }
    let apostrophe =
        tone.rawValue <= (apostropheTones[syllable.final]?.rawValue ?? 0) ? gwoyeuApostrophe : ""
    return "\(tonalForm(basic, syllable.initial, tone))\(apostrophe)\(gwoyeuErhuaSuffix)"
}

/// Spell a syllable in one of the four contour tones, rhotacised or not.
private func spelling(_ syllable: Syllable, _ tone: Tone) -> String {
    syllable.erhua ? rhotacisedTone(syllable, tone) : toneForm(syllable, tone)
}

/// The basic form of a syllable, rhotacised or not, before any tonal rule.
///
/// A neutral syllable with no original tone is written this way.
private func basicSpelling(_ syllable: Syllable) -> String {
    if !syllable.erhua {
        return basicForm(syllable)
    }
    let apostrophe = apostropheTones[syllable.final] != nil ? gwoyeuApostrophe : ""
    return "\(rhotacisedForm(syllable))\(apostrophe)\(gwoyeuErhuaSuffix)"
}

/// Write a syllable in Gwoyeu Romatzyh: 就 jiù becomes `jiow`.
///
/// GR has no toneless form, so a syllable with no tone is written in the first
/// tone. A neutral syllable takes a dot in front of its original tonal
/// spelling (没有 méiyou is `mei.yeou`), or of the basic form where it has no
/// original tone (什么 shénme is `shern.me`).
public func writeGwoyeu(_ syllable: Syllable) -> String {
    if syllable.tone == .neutral {
        let spelt =
            syllable.originalTone == nil || syllable.originalTone == .neutral
            ? basicSpelling(syllable)
            : spelling(syllable, syllable.originalTone!)
        return "\(neutralMark)\(spelt)"
    }
    return spelling(syllable, syllable.tone ?? .first)
}

/// Write a word in Gwoyeu Romatzyh, its syllables run together: 北京 is
/// `beeijing`.
///
/// GR writes an apostrophe where the join is ambiguous (`Pin'in`). This leaves
/// it out.
public func writeGwoyeuWord(_ syllables: [Syllable]) -> String {
    syllables.map(writeGwoyeu).joined()
}
