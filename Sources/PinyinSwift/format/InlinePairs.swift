// The port of pinyinjs's src/format/inline-pairs.ts.

// Taking the quote marks and brackets that have lost their partner out of a
// reading.

private let openerOf = Dictionary(
    uniqueKeysWithValues: inlinePairs.entries.map { ($0.value, $0.key) })

/// Whether a character is a letter or a number, as `/[\p{L}\p{N}]/u` tests.
func isInlineWord(_ character: String) -> Bool {
    guard let scalar = character.unicodeScalars.first else {
        return false
    }
    switch scalar.properties.generalCategory {
    case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
        .decimalNumber, .letterNumber, .otherNumber:
        return true
    default:
        return false
    }
}

/// The reading without the marks whose partner is not in it.
///
/// A quotation of two sentences gets a reading after each, so the opening quote
/// falls in the first reading and the closing quote in the second. Neither is
/// worth keeping alone: `“我去。你呢？”` reads `Wǒ qù.` and `Nǐ ne?`. A pair
/// that is whole inside one reading stays.
///
/// The reading is taken with the marks in it and they are cut out afterwards,
/// so `他说：“我去。` keeps the capital the quote gave it. A mark between two
/// words leaves a space.
func withoutLoneMarks(_ reading: String) -> String {
    let characters = toCharacters(reading)
    let lone = loneMarks(characters)
    if lone.isEmpty {
        return reading
    }
    let kept = characters.enumerated().map { at, character in
        if !lone.contains(at) {
            return character
        }
        let isBetweenWords =
            isInlineWord(characters[js: at - 1] ?? "")
            && isInlineWord(characters[js: at + 1] ?? "")
        return isBetweenWords ? " " : ""
    }
    return kept.joined().replacing(#/ {2,}/#, with: " ").jsTrimmed
}

/// The positions of the marks with no partner, matching each closing mark to the
/// nearest opening mark of its kind still open.
private func loneMarks(_ characters: [String]) -> Set<Int> {
    var open: [String: [Int]] = [:]
    var lone = Set<Int>()
    for (at, character) in characters.enumerated() {
        if inlinePairs.has(character) {
            open[character, default: []].append(at)
        } else if inlineClosers.contains(character) {
            let opener = openerOf[character] ?? ""
            if open[opener]?.popLast() == nil {
                lone.insert(at)
            }
        }
    }
    for at in open.values.joined() {
        lone.insert(at)
    }
    return lone
}
