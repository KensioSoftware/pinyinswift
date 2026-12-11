// The port of tokenisePinyin from pinyinjs's src/accuracy/tokenise.ts.

/// A pinyin string broken down for scoring.
struct TokenisedPinyin: Sendable {
    /// Every syllable in order, as written.
    let syllables: [String]
    /// Indices into ``syllables`` at which a written word begins.
    let wordStarts: Set<Int>
}

/// Whether a scalar is a letter or a number, `\p{L}` or `\p{N}`.
private func isLetterOrNumber(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.properties.generalCategory {
    case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
        .decimalNumber, .letterNumber, .otherNumber:
        true
    default:
        false
    }
}

/// Whether a scalar is a combining mark, `\p{M}`.
private func isMark(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.properties.generalCategory {
    case .nonspacingMark, .spacingMark, .enclosingMark:
        true
    default:
        false
    }
}

/// A word with the punctuation around it removed, so that `wánr.` reads as
/// `wánr`.
///
/// The start and the end are trimmed apart. Combining marks stay at the end,
/// because a decomposed tone mark (`ma` and U+0300) ends the syllable it belongs
/// to. A colon straight after `u` stays as well: it is the `ü` of `nu:` and
/// `lu:`.
private func trimmingPunctuation(_ word: Substring.UnicodeScalarView) -> String {
    guard let start = word.firstIndex(where: isLetterOrNumber) else {
        return ""
    }
    let trimmed = word[start...]
    // The tail is never empty of letters, so this always finds one.
    guard let last = trimmed.lastIndex(where: { isLetterOrNumber($0) || isMark($0) }) else {
        return ""
    }
    let kept = trimmed[...last]
    let tail = trimmed[trimmed.index(after: last)...]
    let keepsColon = tail.first == ":" && (kept.last == "u" || kept.last == "U")
    return String(Substring(kept)) + (keepsColon ? ":" : "")
}

/// Break a pinyin string into syllables, recording where its words begin.
///
/// Words are separated by whitespace, and `splitSyllables` recovers the
/// syllables within a word. A word that cannot be read as pinyin is kept
/// whole as one opaque syllable.
func tokenisePinyin(_ text: String) -> TokenisedPinyin {
    var syllables: [String] = []
    var wordStarts = Set<Int>()

    let words = text.unicodeScalars.split(
        omittingEmptySubsequences: false, whereSeparator: { $0.isJavaScriptWhitespace })
    for rawWord in words {
        let word = trimmingPunctuation(rawWord)
        if word.isEmpty {
            continue
        }
        wordStarts.insert(syllables.count)
        syllables += splitSyllables(word) ?? [word]
    }

    return TokenisedPinyin(syllables: syllables, wordStarts: wordStarts)
}
