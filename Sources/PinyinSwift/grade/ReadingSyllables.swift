// The port of pinyinjs's src/grade/reading-syllables.ts.

/// What a conversion writes between one syllable and the one before it.
///
/// `hyphen` is the boundary 分词连写 writes inside one word, as in
/// 干干净净 `gāngān-jìngjìng`.
enum Junction: String, Sendable {
    case join
    case hyphen
    /// A word boundary: a space, punctuation, or text that is not Han.
    case boundary = "break"
}

/// One syllable of a conversion, with where it is and what precedes it.
struct ReadingSyllable: Sendable {
    /// The piece that writes the syllable.
    let piece: ConvertedPiece
    /// The syllable the piece writes.
    let syllable: Syllable
    let at: Int
    let junction: Junction
}

/// Where each piece's source characters start, in code points.
///
/// Every character of the text is named by exactly one piece, so the
/// positions can be read off the sources.
func sourcePositions(_ pieces: [ConvertedPiece]) -> [Int] {
    var positions: [Int] = []
    var at = 0
    for piece in pieces {
        positions.append(at)
        at += toCharacters(piece.source ?? "").count
    }
    return positions
}

/// What a piece written between two syllables makes of the join. Only a
/// hyphen between syllables that would otherwise run together is not a
/// break.
func junctionOver(_ text: String, _ held: Junction) -> Junction {
    text == "-" && held == .join ? .hyphen : .boundary
}

/// The syllables a conversion writes, with their positions and what joins
/// them.
func readingSyllables(_ pieces: [ConvertedPiece]) -> [ReadingSyllable] {
    let positions = sourcePositions(pieces)
    var syllables: [ReadingSyllable] = []
    // The first syllable of a text begins a word, whatever comes before it.
    var junction = Junction.boundary

    for (at, piece) in pieces.enumerated() {
        guard let syllable = piece.syllable else {
            junction = junctionOver(piece.text, junction)
            continue
        }
        syllables.append(
            ReadingSyllable(
                piece: piece, syllable: syllable, at: positions[js: at] ?? 0, junction: junction))
        junction = .join
    }
    return syllables
}
