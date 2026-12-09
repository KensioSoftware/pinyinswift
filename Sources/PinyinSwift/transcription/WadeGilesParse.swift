// The port of pinyinjs's src/transcription/wade-giles-parse.ts.

/// Take a trailing tone digit off, raised or on the line.
func splitWadeGilesTone(_ text: String) -> (String, Tone?) {
    // /^(.*?)([0-5])$/u: a final digit, after a body with no line terminator.
    let scalars = normaliseSuperscript(text).unicodeScalars
    guard let last = scalars.last, ("0"..."5").contains(last),
        !scalars.dropLast().contains(where: \.isJavaScriptLineTerminator)
    else {
        return (text, nil)
    }
    return (String(scalars.dropLast()), Tone(notation: Int(last.value - 0x30)))
}

/// Normalise a written syllable to the shape the exact index is keyed by.
func normaliseWadeGiles(_ text: String) -> String {
    var scalars = String.UnicodeScalarView()
    for scalar in text.jsTrimmed.nfc.lowercased().unicodeScalars {
        if wadeGilesApostrophes.contains(scalar) {
            scalars.append(contentsOf: wadeGilesApostrophe.unicodeScalars)
        } else {
            scalars.append(scalar)
        }
    }
    return String(scalars)
}

/// Whether `written` is `spelling` with some of its marks dropped, and never
/// added.
///
/// Per mark: `chʻu` has kept its apostrophe and may have lost a diaeresis, so
/// it is 出 chū or 去 qù but not 朱 zhū.
func isMarksDropped(_ spelling: String, _ written: String) -> Bool {
    let units = Array(written.utf16)
    var at = 0
    for character in spelling.unicodeScalars {
        let dropped = wadeGilesDroppedMarks[character]
        let characterUnits = Array(String(character).utf16)
        if characterUnits.count == 1, units[js: at] == characterUnits[0] {
            at += 1
        } else if let dropped, units.jsSlice(at).starts(with: dropped.utf16) {
            at += dropped.utf16.count
        } else {
            return false
        }
    }
    return at == units.count
}

/// Take the 儿化 suffix off a normalised spelling.
///
/// Read loosely the apostrophe may have fallen off, so `-rh` is a suffix too.
/// Read exactly it is not, and `-êrh` is a suffix under neither reading.
func splitWadeGilesErhua(_ spelling: String, _ isLoose: Bool) -> (String, Bool) {
    let suffixes =
        isLoose
        ? [wadeGilesErhuaSuffix, withoutWadeGilesMarks(wadeGilesErhuaSuffix)]
        : [wadeGilesErhuaSuffix]
    guard let suffix = suffixes.first(where: { spelling.jsHasSuffix($0) }) else {
        return (spelling, false)
    }
    return (spelling.utf16Slice(0, spelling.utf16.count - suffix.utf16.count), true)
}
