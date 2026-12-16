// The port of pinyinjs's src/orthography/punctuation.ts. `PunctuationStyle` is
// in decode/ConvertOptions.swift.
//
// The text here is pinyin with combining marks, so every lookup is by Unicode
// scalar rather than by Swift `String` equality (canonical equivalence).

/// How each full-width mark is written in the Latin script.
///
/// Only marks with an exact Latin equivalent. Brackets and quotation marks are
/// left alone deliberately.
private let latinPunctuation: [Unicode.Scalar: String] = [
    "。": ".",
    "，": ",",
    "、": ",",
    "；": ";",
    "：": ":",
    "？": "?",
    "！": "!",
]

/// Marks that take a space after them but not before.
private let spaceAfter: Set<String> = [".", ",", ";", ":", "?", "!"]

/// Marks that close something, which take the space of a mark just inside
/// them: “我会回来，”汤姆说 is `“Wǒ huì huílai,” Tāngmǔ shuō`.
private let closing: Set<Unicode.Scalar> = [
    "”",
    "’",
    "」",
    "』",
    "）",
    ")",
    "》",
    "〉",
    "】",
    "]",
]

/// The one scalar a character is, or `nil` for anything else (including the
/// `""` pinyinjs reads past the ends of the array).
private func soleScalar(_ character: String) -> Unicode.Scalar? {
    let scalars = character.unicodeScalars
    guard let first = scalars.first, scalars.count == 1 else {
        return nil
    }
    return first
}

/// `CLOSING.has(character)`.
private func isClosing(_ character: String) -> Bool {
    soleScalar(character).map { closing.contains($0) } ?? false
}

/// `LATIN_PUNCTUATION.get(character)`.
private func latinOf(_ character: String) -> String? {
    soleScalar(character).flatMap { latinPunctuation[$0] }
}

/// Rewrite Chinese punctuation in the Latin script.
///
/// Full-width marks carry their own trailing space in the glyph, so `你好，世界`
/// is `Nǐ hǎo, shìjiè`. A space is added after a mark only when something
/// follows it.
func toLatinPunctuation(_ text: String) -> String {
    rewriteParts([text], latinCharacters)[js: 0] ?? text
}

/// The same, over parts that are kept separate rather than joined into a
/// string.
func toLatinPunctuationParts(_ parts: [String]) -> [String] {
    rewriteParts(parts, latinCharacters)
}

/// Whether a space belongs after the character at a position, given what
/// follows it.
private func isSpacedBefore(_ next: String?) -> Bool {
    guard let next else {
        return false
    }
    return !next.isIdentical(to: " ") && !isClosing(next)
}

/// Whether the closing marks ending at a position close straight after a
/// full-width mark that takes a space.
private func closesSpacedMark(_ characters: [String], _ at: Int) -> Bool {
    var before = at - 1
    while isClosing(characters[js: before] ?? "") {
        before -= 1
    }
    guard let latin = latinOf(characters[js: before] ?? "") else {
        return false
    }
    return spaceAfter.contains(latin)
}

/// The quotation and title marks, which are written apart from the words
/// outside them.
///
/// GB/T 16159-2012 6.1.11 writes “轰隆”一声 as `“hōnglōng” yī shēng`. The
/// full-width glyphs carry their own space and the pinyin beside them does
/// not. Brackets are left as they were: a full-width bracket still shows its
/// space.
private let openingQuotes: Set<Unicode.Scalar> = ["“", "‘", "「", "『", "《", "〈"]
private let closingQuotes: Set<Unicode.Scalar> = ["”", "’", "」", "』", "》", "〉"]

/// Whether the closing mark at a position ends a quotation.
///
/// `’` is also the English apostrophe, and `don’t` and `l’homme` have letters
/// either side of it just as `‘cí’word` does. It closes a quotation only when a
/// `‘` before it is still open. The other closing marks always do, even when
/// the opening mark is in text not passed here.
private func closesQuotation(_ closer: String, _ characters: [String], _ at: Int) -> Bool {
    if closer != "’" {
        return soleScalar(closer).map { closingQuotes.contains($0) } ?? false
    }
    var before = at - 1
    while before >= 0 {
        if characters[before] == "‘" {
            return true
        }
        if characters[before] == "’" {
            return false
        }
        before -= 1
    }
    return false
}

/// Whether a character is part of a word: a letter or a digit, as
/// `/[\p{L}\p{N}]/u` tests it.
func isWordCharacter(_ character: String?) -> Bool {
    guard let character else {
        return false
    }
    return character.unicodeScalars.contains { scalar in
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
            .decimalNumber, .letterNumber, .otherNumber:
            true
        default:
            false
        }
    }
}

/// Whether a character is a single combining mark, as `/^\p{M}$/u` tests it.
private func isMark(_ character: String?) -> Bool {
    guard let scalar = character.flatMap(soleScalar) else {
        return false
    }
    switch scalar.properties.generalCategory {
    case .nonspacingMark, .spacingMark, .enclosingMark:
        return true
    default:
        return false
    }
}

/// Whether a word ends just before a position.
///
/// A decomposed `shuō` ends in a combining macron (U+0304). The marks are
/// stepped over to reach the letter that carries them.
private func endsWordBefore(_ characters: [String], _ at: Int) -> Bool {
    var before = at - 1
    while isMark(characters[js: before]) {
        before -= 1
    }
    return isWordCharacter(characters[js: before])
}

/// Rewrite each Chinese mark in the Latin script, character by character.
private let latinCharacters: RewriteCharacters = { characters in
    characters.enumerated().map { at, character in
        let next = characters[js: at + 1]
        if let scalar = soleScalar(character), openingQuotes.contains(scalar) {
            return endsWordBefore(characters, at) ? " \(character)" : character
        }
        if isClosing(character) {
            let isBeforeWord =
                isWordCharacter(next) && closesQuotation(character, characters, at)
            return isBeforeWord || (closesSpacedMark(characters, at) && isSpacedBefore(next))
                ? "\(character) "
                : character
        }
        guard let latin = latinOf(character) else {
            return character
        }
        return spaceAfter.contains(latin) && isSpacedBefore(next) ? "\(latin) " : latin
    }
}
