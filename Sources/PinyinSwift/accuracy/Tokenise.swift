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

/// A word with the punctuation at either end removed, so that `wánr.` reads
/// as `wánr`.
private func trimmingPunctuation(_ word: Substring.UnicodeScalarView) -> String {
    guard let start = word.firstIndex(where: isLetterOrNumber),
        let end = word.lastIndex(where: isLetterOrNumber)
    else {
        return ""
    }
    return String(Substring(word[start...end]))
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
