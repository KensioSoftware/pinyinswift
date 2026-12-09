// The port of pinyinjs's src/transcription/gwoyeu-vowels.ts.

/// The sonorant initials, which swap what the first two tones do.
///
/// A syllable beginning l-, m-, n- or r- takes an `-h-` as its second letter
/// in the first tone and is left alone in the second: 媽 mā is `mha` and 麻 má
/// is `ma`.
let sonorantInitials: Set<Initial> = [.l, .m, .n, .r]

/// The letters that count as a vowel for the tonal rules.
///
/// `y` is the empty rhyme and `è` is pinyin's ê. Both are the whole of the rime
/// they appear in.
let gwoyeuVowels = "aeiouyè"

/// The vowels a tone mark can sit on in pinyin, in the order the third tone's
/// doubling tries them.
let mainVowels = ["a", "o", "e"]

/// Whether a letter is one the tonal rules treat as a vowel.
///
/// The empty string and `nil` are not, which matters for the letter before the
/// first one of a spelling.
func isVowel(_ letter: String?) -> Bool {
    guard let letter, !letter.isEmpty else {
        return false
    }
    return gwoyeuVowels.utf16.jsIndex(of: letter.utf16) != nil
}

/// Where the rime's vowels start and end, in UTF-16 offsets.
///
/// A spelling with no vowel letter (the syllabic nasals) falls back to its last
/// letter.
func vowelSpan(_ form: String) -> (Int, Int) {
    let length = form.utf16.count
    var start = 0
    while start < length && !isVowel(form.jsCharacter(at: start)) {
        start += 1
    }
    if start == length {
        return (length - 1, length - 1)
    }
    var end = start
    while isVowel(form.jsCharacter(at: end + 1)) {
        end += 1
    }
    return (start, end)
}
