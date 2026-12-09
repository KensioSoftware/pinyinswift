// The port of pinyinjs's src/decode/constituents.ts.

/// The shortest word that can divide into two: 展覽 + 館 is three characters.
private let shortestDivisible = 3

/// Where a word divides, as the syllable counts of its two halves.
///
/// A division is only proposed where both halves are words in their own
/// right. The most even division wins, and the one whose rarer half is less
/// rare breaks a tie: 水彩筆 is 水彩 + 筆. `nil` where nothing qualifies.
func divisionOf(
    _ dictionary: PinyinDictionary, _ word: String, _ reading: [Syllable]
) -> (Int, Int)? {
    let characters = toCharacters(word)
    // 儿化 folds two characters into one syllable, so a reading shorter than
    // the word cannot be cut at a character boundary.
    if characters.count < shortestDivisible || characters.count != reading.count {
        return nil
    }

    var best: (Int, Int)?
    var bestScore: (Double, Double)?
    var at = 1
    while at < characters.count {
        defer { at += 1 }
        let left = dictionary.lookup(characters.jsSlice(0, at).joined())
        let right = dictionary.lookup(characters.jsSlice(at).joined())
        guard let left, let right else {
            continue
        }
        let score = (
            Swift.abs(Double(at) - Double(characters.count) / 2),
            jsMax(left.cost, right.cost)
        )
        if bestScore == nil
            || score.0 < bestScore!.0
            || (score.0 == bestScore!.0 && score.1 < bestScore!.1)
        {
            best = (at, characters.count - at)
            bestScore = score
        }
    }
    return best
}

/// `Math.max` of two numbers, which is `NaN` if either is.
private func jsMax(_ a: Double, _ b: Double) -> Double {
    a.isNaN || b.isNaN ? .nan : Swift.max(a, b)
}
