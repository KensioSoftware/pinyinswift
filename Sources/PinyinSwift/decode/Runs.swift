// The port of pinyinjs's src/decode/runs.ts.

/// A stretch of text that is all Han characters or all something else.
struct TextRun: Sendable {
    let text: String
    let isHan: Bool
}

/// Whether a code point is in the Han script, as `/\p{Script=Han}/u` tests.
func isHanScalar(_ scalar: Unicode.Scalar) -> Bool {
    String(scalar).wholeMatch(of: hanPattern) != nil
}

nonisolated(unsafe) private let hanPattern = #/\p{Script=Han}/#.matchingSemantics(.unicodeScalar)

/// Split a text into runs of Han and runs of everything else.
func splitRuns(_ text: String) -> [TextRun] {
    var runs: [TextRun] = []
    var current = ""
    var currentIsHan: Bool?
    for scalar in text.unicodeScalars {
        let isHan = isHanScalar(scalar)
        if currentIsHan == nil {
            currentIsHan = isHan
        } else if isHan != currentIsHan {
            runs.append(TextRun(text: current, isHan: currentIsHan!))
            current = ""
            currentIsHan = isHan
        }
        current.unicodeScalars.append(scalar)
    }
    if let currentIsHan {
        runs.append(TextRun(text: current, isHan: currentIsHan))
    }
    return runs
}

/// The Han characters either side of a run, for reading a number in it.
func surroundingCharacters(_ runs: [TextRun], _ at: Int) -> NumeralContext {
    let previous = runs[js: at - 1]
    let next = runs[js: at + 1]
    return NumeralContext(
        following: next?.isHan == true ? (toCharacters(next!.text).first ?? "") : "",
        preceding: previous?.isHan == true ? (toCharacters(previous!.text).last ?? "") : ""
    )
}
