// The port of pinyinjs's src/transcription/gwoyeu-first-second.ts.

/// Tone 1: the basic form, with `-h-` inserted after a sonorant initial.
func firstTone(_ form: String, _ initial: Initial) -> String {
    sonorantInitials.contains(initial)
        ? "\(form.utf16Slice(0, 1))h\(form.utf16Slice(1))"
        : form
}

/// The i or u a glide can be written on, turned into y or w.
///
/// The i or u has to be the medial, so it may not follow a vowel. A rime that
/// is nothing but the medial keeps it after the glide: `i` becomes `yi`.
func glided(_ form: String) -> String? {
    for (letter, glide) in [("i", "y"), ("u", "w")] {
        if let at = form.jsIndex(of: letter), !isVowel(form.jsCharacter(at: at - 1)) {
            let rest = form.utf16Slice(at + 1)
            return "\(form.utf16Slice(0, at))\(glide)\(rest.isEmpty ? letter : rest)"
        }
    }
    return nil
}

/// Tone 2: i/u to y/w, or an `-r` after the vowels.
func secondTone(_ form: String, _ initial: Initial) -> String {
    if sonorantInitials.contains(initial) {
        return form
    }
    if let glide = glided(form) {
        return glide
    }
    let (_, end) = vowelSpan(form)
    return "\(form.utf16Slice(0, end + 1))r\(form.utf16Slice(end + 1))"
}

/// The i or u a third tone can be swapped for e or o.
///
/// The letter has to sit beside a vowel. Where both an i and a u are there,
/// the first one changes, so 交 jiǎo is `jeau`. The swap is abandoned where it
/// would write `ee` or `oo`, which are the doubling.
func swapped(_ form: String) -> String? {
    let found = [("i", "e"), ("u", "o")]
        .compactMap { letter, swap in form.jsIndex(of: letter).map { ($0, swap) } }
        .stableSorted { $0.0 < $1.0 }
        .first
    guard let (at, swap) = found else {
        return nil
    }
    let before = form.jsCharacter(at: at - 1)
    let after = form.jsCharacter(at: at + 1)
    let isBeside = isVowel(before) || isVowel(after)
    let isDoubles = before == swap || after == swap
    return isBeside && !isDoubles
        ? "\(form.utf16Slice(0, at))\(swap)\(form.utf16Slice(at + 1))"
        : nil
}
