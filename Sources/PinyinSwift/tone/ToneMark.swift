// The port of pinyinjs's src/tone/tone-mark.ts.

/// The combining diacritics that write tones 1 to 4, in tone order.
///
/// The code works on combining marks, so ü, ê and the syllabic consonants of
/// 呣 and 嗯 need no special cases. Unicode composes what it can and leaves the
/// rest decomposed.
private let toneDiacritics: [Unicode.Scalar] = [
    "\u{0304}",  // combining macron, tone 1
    "\u{0301}",  // combining acute accent, tone 2
    "\u{030C}",  // combining caron, tone 3
    "\u{0300}",  // combining grave accent, tone 4
]

/// The vowels that take the tone mark ahead of any other, in priority order.
private let preferredToneVowels: [UInt16] = ["a", "o", "e"].map { Character($0).utf16.first! }

/// The vowels that carry the tone mark when no preferred vowel is present.
private let secondaryToneVowels: Set<UInt16> = Set("iuüê".utf16)

/// The consonants that carry the tone mark in a syllable with no vowel, such
/// as 呣 (ḿ) and 嗯 (ňg).
private let syllabicConsonants: Set<UInt16> = Set("mn".utf16)

private func isToneDiacritic(_ scalar: Unicode.Scalar) -> Bool {
    toneDiacritics.contains(scalar)
}

/// The combining diacritic a tone is written with, or the empty string for
/// the neutral tone.
///
/// Yale's `jr` and `sz` have no vowel, so a romanisation that writes them
/// places the mark itself.
public func toneDiacritic(_ tone: Tone) -> String {
    tone == .neutral ? "" : String(toneDiacritics[tone.rawValue - 1])
}

/// Remove any tone diacritics, leaving the plain syllable.
///
/// The diaeresis of ü stays, so ǚ becomes ü.
public func stripToneMarks(_ text: String) -> String {
    var scalars = String.UnicodeScalarView()
    scalars.append(contentsOf: text.nfd.unicodeScalars.filter { !isToneDiacritic($0) })
    return String(scalars).nfc
}

/// How many tone diacritics a text carries.
///
/// A syllable carries one tone, so a second mark on a run of letters starts a
/// second syllable. `dìèr` is 第二 with the apostrophe left out.
public func countToneMarks(_ text: String) -> Int {
    text.nfd.unicodeScalars.count(where: isToneDiacritic)
}

/// How each tone is written raised.
///
/// Pinyin's superscript notation and Wade-Giles use these. The neutral tone is
/// written ⁵, so superscript is the numeric notation raised and the two read
/// back alike.
public let superscriptTones: [Tone: String] = [
    .first: "¹",
    .second: "²",
    .third: "³",
    .fourth: "⁴",
    .neutral: "⁵",
]

/// The plain digit each raised digit stands for. Zero is the neutral tone in
/// one convention, so ⁰ is read too.
private let superscriptDigits: [Unicode.Scalar: Unicode.Scalar] = [
    "⁰": "0",
    "¹": "1",
    "²": "2",
    "³": "3",
    "⁴": "4",
    "⁵": "5",
]

/// Rewrite raised tone digits as plain ones.
public func normaliseSuperscript(_ text: String) -> String {
    var scalars = String.UnicodeScalarView()
    scalars.append(contentsOf: text.unicodeScalars.map { superscriptDigits[$0] ?? $0 })
    return String(scalars)
}

/// The tone written by the diacritics of a tone-marked syllable.
///
/// Returns `nil` when no tone is written, which differs from the neutral tone.
/// `de` in 我的 wǒ de is neutral. The `bei` someone typed for 北 has no tone
/// written at all. When a text carries more than one mark, the lowest tone
/// among them wins.
public func toneFromMarks(_ text: String) -> Tone? {
    let scalars = Set(text.nfd.unicodeScalars)
    for (index, diacritic) in toneDiacritics.enumerated() where scalars.contains(diacritic) {
        return Tone(rawValue: index + 1)
    }
    return nil
}

/// The UTF-16 offset of the character that carries the tone mark in the NFC
/// form of a toneless syllable, or `nil` if nothing can carry one.
///
/// The mark goes on a, else on o or e, else on the last of i, u, ü and ê. That
/// last rule puts the mark on the u of iu and the i of ui. A syllable with no
/// vowel takes it on its first m or n.
private func toneMarkTarget(_ toneless: String) -> Int? {
    let lowerCase = Array(toneless.lowercased().utf16)
    for vowel in preferredToneVowels {
        if let index = lowerCase.firstIndex(of: vowel) {
            return index
        }
    }
    if let index = lowerCase.lastIndex(where: secondaryToneVowels.contains) {
        return index
    }
    return lowerCase.firstIndex(where: syllabicConsonants.contains)
}

/// Write a tone onto a syllable as a diacritic.
///
/// Any tone marks already present are replaced. The neutral tone and a `nil`
/// tone add no mark. A text with nothing that can carry a mark comes back
/// without one.
public func applyToneMark(_ syllable: String, _ tone: Tone?) -> String {
    let toneless = stripToneMarks(syllable).nfc
    guard let tone, tone != .neutral, let target = toneMarkTarget(toneless) else {
        return toneless
    }
    return
        (toneless.utf16Slice(0, target + 1) + toneDiacritic(tone) + toneless.utf16Slice(target + 1))
        .nfc
}
