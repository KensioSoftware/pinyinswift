// The port of pinyinjs's src/orthography/number-rewrite.ts.

/// Write words again as the parts of a number, a fraction or a decimal.
///
/// The first part keeps the separator of the first word.
func rewritten(_ covered: [DecodedWord], _ parts: [NumberPart]) -> [DecodedWord] {
    let characters = covered.flatMap { toCharacters($0.text) }
    let reading = covered.flatMap(\.reading)
    let separator = covered.first?.separator
    let isKnown = covered.allSatisfy(\.isKnown)
    var at = 0
    return parts.enumerated().map { index, part in
        let from = at
        at += part.length
        var word = DecodedWord(
            text: characters.jsSlice(from, at).joined(),
            reading: reading.jsSlice(from, at),
            isProperNoun: false,
            partOfSpeech: "m",
            isKnown: isKnown
        )
        if part.isHyphenated {
            word.separator = .hyphen
        } else if index == 0, let separator {
            word.separator = separator
        }
        return word
    }
}
