// The port of pinyinjs's src/transcription/gwoyeu-tonal-forms.ts.

/// The four contour tones GR spells into a syllable, for building the index.
///
/// The neutral tone is the dot and has no spelling of its own.
let contourTones: [Tone] = [.first, .second, .third, .fourth]

/// Tone 3, where the swap does not apply: double the main vowel.
///
/// The main vowel is the one a pinyin tone mark would sit on, so 請 qǐng is
/// `chiing` and 給 gěi is `geei`.
private func doubled(_ form: String) -> String {
    let (start, end) = vowelSpan(form)
    let rime = form.utf16Slice(start, end + 1)
    let main = mainVowels.lazy.compactMap { rime.jsIndex(of: $0) }.first
    let at = start + (main ?? rime.utf16.count - 1)
    return "\(form.utf16Slice(0, at + 1))\(form.utf16Slice(at, at + 1))\(form.utf16Slice(at + 1))"
}

/// Tone 3: i/u to e/o beside a vowel, or the main vowel doubled.
private func thirdTone(_ form: String) -> String {
    swapped(form) ?? doubled(form)
}

/// Tone 4: change or double the last letter, or add `-h`.
///
/// The u of `iu` is the ü, so 去 qù is `chiuh` and not `chiw`.
func fourthTone(_ form: String) -> String {
    let length = form.utf16.count
    let last = form.utf16Slice(length - 1)
    let before = form.utf16Slice(length - 2, length - 1)
    if last == "i" && isVowel(before) {
        return "\(form.utf16Slice(0, length - 1))y"
    }
    if last == "u" && isVowel(before) && before != "i" {
        return "\(form.utf16Slice(0, length - 1))w"
    }
    if form.jsHasSuffix("ng") {
        return "\(form.utf16Slice(0, length - 2))nq"
    }
    if last == "n" || last == "l" {
        return "\(form)\(last)"
    }
    return "\(form)h"
}

/// Put the y- or w- on a syllable that has no initial, in tones 3 and 4.
///
/// The letter replaced is a medial, so it goes only when a different vowel
/// follows it: `iuh` becomes `yuh`, `ih` becomes `yih` and `ii` becomes `yii`.
func zeroInitial(_ form: String, _ basic: String) -> String {
    let onset = basic.utf16Slice(0, 1)
    if onset != "i" && onset != "u" {
        return form
    }
    let glide = onset == "i" ? "y" : "w"
    let next = form.jsCharacter(at: 1)
    let isMedial = form.utf16Slice(0, 1) == onset && isVowel(next) && next != onset
    return "\(glide)\(isMedial ? form.utf16Slice(1) : form)"
}

/// Apply the tonal rules to a basic form. `tone` is one of the four contour
/// tones.
func tonalForm(_ basic: String, _ initial: Initial, _ tone: Tone) -> String {
    if tone == .first {
        return firstTone(basic, initial)
    }
    if tone == .second {
        return secondTone(basic, initial)
    }
    let changed = tone == .third ? thirdTone(basic) : fourthTone(basic)
    return initial == .zero ? zeroInitial(changed, basic) : changed
}
