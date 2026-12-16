// The port of pinyinjs's src/orthography/capitals.ts. `CapitalStyle` is in
// decode/ConvertOptions.swift.
//
// The text here is pinyin with combining marks, so every comparison is by
// Unicode scalar: the sets hold scalars, and a character (one scalar, from
// `toCharacters`) is looked up by its scalar rather than as a Swift `String`,
// whose equality is canonical equivalence.

/// Punctuation a sentence ends with, in either script.
private let sentenceEndings: Set<Unicode.Scalar> = [".", "!", "?", "。", "！", "？"]

/// Marks a colon introduces quoted speech with: 他说：“你好。”
private let colons: Set<Unicode.Scalar> = [":", "："]

/// Quotation marks that open a quotation, in either script.
private let openingQuotes: Set<Unicode.Scalar> = ["“", "‘", "「", "『"]

/// Whether a character (one scalar) is in a set of scalars. A string that is
/// not exactly one scalar never is, as a `Set<string>` of single characters
/// would not hold it.
private func isIn(_ set: Set<Unicode.Scalar>, _ character: String) -> Bool {
    let scalars = character.unicodeScalars
    guard let first = scalars.first, scalars.count == 1 else {
        return false
    }
    return set.contains(first)
}

/// `/\d/u.test(text)`: whether a text holds an ASCII digit.
private func hasDigit(_ text: String) -> Bool {
    text.unicodeScalars.contains { ("0"..."9").contains($0) }
}

/// Whether a character ends a sentence where it stands.
///
/// A full stop with a digit either side of it is a decimal point: 75.5元 is a
/// price and not two sentences. Only the half-width stop can be one.
private func isEnding(_ character: String, _ characters: [String], _ at: Int) -> Bool {
    if !isIn(sentenceEndings, character) {
        return false
    }
    return
        !(character.isIdentical(to: ".")
        && hasDigit(characters[js: at - 1] ?? "")
        && hasDigit(characters[js: at + 1] ?? ""))
}

/// `/(?:…|\.\.\.)\s*$/u.test(text)`: an ellipsis closing the text, which ends a
/// sentence trailing off: 一千年前……
///
/// Only at the end. An ellipsis inside a line is a pause.
private func endsWithEllipsis(_ text: String) -> Bool {
    var scalars = Array(text.unicodeScalars)
    while let last = scalars.last, last.isJavaScriptWhitespace {
        scalars.removeLast()
    }
    if scalars.last == "…" {
        return true
    }
    return scalars.count >= 3 && scalars.suffix(3).allSatisfy { $0 == "." }
}

/// Quotation marks a sentence's closing mark may follow: 他说“我走了”。
private let closingQuotes: Set<Unicode.Scalar> = ["”", "’", "」", "』"]

/// Whether the text after a Han run starts by ending a sentence.
///
/// The 。 of 我了解了。 does, and so does the 。 of “我了解了。” inside its
/// quotation mark and the one after it in “我了解了”。 Spaces before the mark
/// are skipped. A comma does not end a sentence. An ellipsis does where a
/// closing mark follows it (我了解了……！) or where it ends the text, as
/// `isSentence` reads it: `isLast` says whether anything comes after this text.
func startsBySentenceEnding(_ text: String, _ isLast: Bool) -> Bool {
    // `text.trimStart().replace(/^[”’」』]*/u, "")`
    var scalars = Substring(text).unicodeScalars.drop { $0.isJavaScriptWhitespace }
    scalars = scalars.drop { closingQuotes.contains($0) }
    let rest = String(String.UnicodeScalarView(scalars))
    // `/^(?:…|\.\.\.)/u`
    if scalars.first == "…" || scalars.prefix(3).elementsEqual("...".unicodeScalars) {
        // `rest.replace(/^(?:…|\.)+/u, "")`
        let tail = String(String.UnicodeScalarView(scalars.drop { $0 == "…" || $0 == "." }))
        let after = toCharacters(tail)
        if !after.isEmpty && isEnding(after[0], after, 0) {
            return true
        }
        return isLast && endsWithEllipsis(rest)
    }
    let characters = toCharacters(rest)
    return isEnding(characters[js: 0] ?? "", characters, 0)
}

/// Marks that end a clause inside a sentence, in either script.
private let clauseEndings: Set<String> = [",", ";", ":", "，", "；", "："]

/// Whether the text after a Han run starts with a comma, semicolon or colon.
///
/// Spaces and closing quotation marks before the mark are skipped, as
/// ``startsBySentenceEnding(_:_:)`` skips them.
func startsByClauseEnding(_ text: String) -> Bool {
    // `text.trimStart().replace(/^[”’」』]*/u, "").trimStart()`
    var scalars = Substring(text).unicodeScalars.drop { $0.isJavaScriptWhitespace }
    scalars = scalars.drop { closingQuotes.contains($0) }
    scalars = scalars.drop { $0.isJavaScriptWhitespace }
    let rest = toCharacters(String(String.UnicodeScalarView(scalars)))
    return clauseEndings.contains(rest[js: 0] ?? "")
}

/// Whether text is punctuated as a sentence rather than quoted as a word.
func isSentence(_ text: String) -> Bool {
    let characters = toCharacters(text)
    return endsWithEllipsis(text)
        || characters.enumerated().contains { at, character in
            isEnding(character, characters, at)
        }
}

/// Capitalise the first letter of a word.
///
/// `text.slice(0, 1).toUpperCase() + text.slice(1)`, by UTF-16 code unit. A
/// first code unit that is half a surrogate pair is left as it is, as
/// JavaScript's `toUpperCase` leaves a lone surrogate.
func capitaliseWord(_ text: String) -> String {
    let units = Array(text.utf16)
    guard let first = units.first else {
        return ""
    }
    if UTF16.isLeadSurrogate(first) || UTF16.isTrailSurrogate(first) {
        return text
    }
    return String(decoding: [first], as: UTF16.self).uppercased()
        + String(decoding: units[1...], as: UTF16.self)
}

/// Capitalise the first letter of each sentence.
///
/// Applied only when the source text is punctuated as a sentence: 学生 converts
/// to `xuésheng`, and 这是我的书。 to `Zhè shì wǒ de shū.` Anything that is not
/// a letter is passed over rather than ending the search. Speech a colon
/// introduces is a sentence of its own.
func capitaliseSentences(_ text: String) -> String {
    rewriteParts([text], capitaliseCharacters)[js: 0] ?? text
}

/// The same, over parts that are kept separate rather than joined into a
/// string.
func capitaliseSentenceParts(_ parts: [String]) -> [String] {
    rewriteParts(parts, capitaliseCharacters)
}

/// Capitalise the first letter of each sentence, character by character.
private let capitaliseCharacters: RewriteCharacters = { characters in
    var isPending = true
    var previous = ""

    return characters.enumerated().map { at, character in
        if isPending, !character.lowercased().isIdentical(to: character.uppercased()) {
            isPending = false
            previous = character
            return character.uppercased()
        }
        if isEnding(character, characters, at)
            || (isIn(openingQuotes, character) && isIn(colons, previous))
        {
            isPending = true
        }
        if !character.jsTrimmed.isEmpty {
            previous = character
        }
        return character
    }
}
