// The port of pinyinjs's src/decode/number-pieces.ts.

/// Whether a code point is a letter or a number, as `/[\p{L}\p{N}]/u` tests.
func isWordlike(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.properties.generalCategory {
    case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
        .decimalNumber, .letterNumber, .otherNumber:
        true
    default:
        false
    }
}

/// Whether two texts that meet need a space between them.
///
/// `before.at(-1)` and `after[0]` are UTF-16 code units in pinyinjs, so a
/// surrogate pair on either side is never word-like.
func isSpaced(_ before: String, _ after: String) -> Bool {
    func wordlike(_ unit: UInt16?) -> Bool {
        guard let unit, let scalar = Unicode.Scalar(unit) else {
            return false
        }
        return isWordlike(scalar)
    }
    return wordlike(before.utf16.last) && wordlike(after.utf16.first)
}

/// A number's syllables in the words it is written as.
func groupedPieces(
    _ spelled: [String],
    _ said: [Syllable],
    _ words: [Int],
    _ apostrophe: ApostropheStyle
) -> [ConvertedPiece] {
    var pieces: [ConvertedPiece] = []
    var at = 0
    for length in words {
        if at > 0 {
            pieces.append(plainPiece(" "))
        }
        let group = spelled.jsSlice(at, at + length)
        for (index, text) in markWord(group, apostrophe).enumerated() {
            pieces.append(
                ConvertedPiece(
                    text: text, syllable: said[js: at + index], source: nil, confidence: nil))
        }
        at += length
    }
    return pieces
}

/// A read number as pieces.
func numberPieces(
    _ said: [Syllable],
    _ segment: NumeralSegment,
    _ written: Written
) -> [ConvertedPiece] {
    let spelled = said.map { writeSyllable($0, notation: written.notation) }
    if segment.style == .digits {
        return read(
            spelled.enumerated().flatMap { at, text in
                (at == 0 ? [] : [plainPiece(" ")])
                    + [
                        ConvertedPiece(
                            text: text, syllable: said[js: at], source: nil, confidence: nil)
                    ]
            },
            segment.text
        )
    }
    let isNumbered = written.notation == .numbers || written.notation == .superscript
    let apostrophe: ApostropheStyle = isNumbered ? .never : written.apostrophe
    if let words = segment.words {
        return read(groupedPieces(spelled, said, words, apostrophe), segment.text)
    }
    return read(
        markWord(spelled, apostrophe).enumerated().map { at, text in
            ConvertedPiece(text: text, syllable: said[js: at], source: nil, confidence: nil)
        },
        segment.text
    )
}

/// Name the number's source text on its first syllable.
func read(_ pieces: [ConvertedPiece], _ source: String) -> [ConvertedPiece] {
    guard let first = pieces.firstIndex(where: { $0.syllable != nil }) else {
        return pieces
    }
    return pieces.enumerated().map { at, piece in at == first ? piece.with(source: source) : piece }
}

/// What stands in for a run's edge when deciding on a space: a letter for
/// Han, nothing otherwise.
func runEdge(_ isHan: Bool) -> String {
    isHan ? "a" : ""
}
