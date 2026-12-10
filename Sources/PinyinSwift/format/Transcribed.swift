// The port of pinyinjs's src/format/transcribed.ts.

/// Whether a code point is a letter, as `/\p{L}/u` tests.
private func isLetter(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.properties.generalCategory {
    case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter:
        true
    default:
        false
    }
}

/// Whether a piece was written with a capital.
///
/// Read off the text the conversion produced, since capitals are settled
/// against the whole sentence and a bare syllable keeps none of that.
func isCapitalised(_ text: String) -> Bool {
    guard let first = text.unicodeScalars.first(where: isLetter) else {
        return false
    }
    let letter = String(first)
    return !letter.isIdentical(to: letter.lowercased())
}

/// Put a capital back on a transcribed word. Only the first letter takes it.
func capitalised(_ text: String) -> String {
    let scalars = text.unicodeScalars
    guard let at = scalars.firstIndex(where: isLetter) else {
        return text
    }
    return String(scalars[..<at]) + String(scalars[at]).uppercased()
        + String(scalars[scalars.index(after: at)...])
}

/// Whether a piece is a mark pinyin writes and another system does not.
///
/// The hyphen of `gāngān-jìngjìng` is the whole of it. A piece naming no
/// source is pinyin's own. The space between two words is pinyin's too and is
/// kept, since every system puts one there.
func isPinyinMark(_ piece: ConvertedPiece) -> Bool {
    piece.syllable == nil && piece.source == nil && !piece.text.jsTrimmed.isEmpty
}
