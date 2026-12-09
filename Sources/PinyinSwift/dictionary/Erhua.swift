// The reading half of pinyinjs's src/dictionary/erhua.ts.

private let er = "儿"
private let erHant = "兒"

/// Whether a word of more than one code unit ends in 儿 or 兒.
func isErFinal(_ word: String) -> Bool {
    word.utf16.count > 1 && (word.jsHasSuffix(er) || word.jsHasSuffix(erHant))
}

/// Whether a character is 儿 or 兒.
func isErCharacter(_ character: String) -> Bool {
    character.isIdentical(to: er) || character.isIdentical(to: erHant)
}

/// A syllable with the r suffix attached: 那 + 儿 is `nàr`.
///
/// A bare `e` or `er` becomes `er` itself, keeping its tone and nothing else.
func withErhua(_ syllable: Syllable) -> Syllable {
    if syllable.initial == .zero && (syllable.final == .e || syllable.final == .er) {
        return Syllable(initial: .zero, final: .er, tone: syllable.tone)
    }
    var attached = syllable
    attached.erhua = true
    return attached
}
