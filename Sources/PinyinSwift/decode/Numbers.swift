// The port of pinyinjs's src/decode/numbers.ts.

/// What lies around a run of non-Han text, for reading the numbers in it.
struct RunContext: Sendable {
    struct After: Sendable {
        let character: String
        let syllable: Syllable?
        let word: String?
    }

    struct Before: Sendable {
        let character: String
        let syllable: Syllable?
    }

    let after: After
    let before: Before?
    let isAfterHan: Bool
}

/// What lies around the run at a position, once the Han runs are decoded.
func surrounding(_ runs: [TextRun], _ decoded: [[ScoredWord]], _ at: Int) -> RunContext {
    let characters = surroundingCharacters(runs, at)
    let next = decoded[js: at + 1]?.first?.word
    let previous = decoded[js: at - 1]?.last?.word
    return RunContext(
        after: RunContext.After(
            character: characters.following,
            syllable: next?.reading.first,
            word: next?.text
        ),
        before: RunContext.Before(
            character: characters.preceding,
            syllable: previous?.reading.last
        ),
        isAfterHan: runs[js: at - 1]?.isHan == true
    )
}

/// Write a non-Han run, saying the numbers in it.
func writeNumbers(
    _ text: String,
    _ segments: [NumeralSegment],
    _ context: RunContext,
    _ written: Written,
    _ sandhi: SandhiOptions?
) -> [ConvertedPiece] {
    if segments.allSatisfy({ $0.reading == nil }) {
        return [sourcePiece(text)]
    }
    var pieces: [ConvertedPiece] = []
    var before = runEdge(context.isAfterHan)

    for (index, segment) in segments.enumerated() {
        if isSpaced(before, segment.text) {
            pieces.append(plainPiece(" "))
        }
        if segment.reading == nil {
            pieces.append(sourcePiece(segment.text))
        } else {
            let around = surroundingsOf(context, index, segments.count)
            let said = saidNumeral(segment, context.after.syllable, sandhi, around)
            pieces += numberPieces(said, segment, written)
        }
        before = pieces.last?.text ?? before
    }
    if isSpaced(before, runEdge(!context.after.character.isEmpty))
        && !isMonthNumber(segments.last, context)
    {
        pieces.append(plainPiece(" "))
    }
    return pieces
}
