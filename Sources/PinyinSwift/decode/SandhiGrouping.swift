// The port of pinyinjs's src/decode/sandhi-grouping.ts.
//
// How the syllables group, and the two things sandhi reads out of a grouping:
// the junctions third-tone sandhi applies at, and the word ends 一 reads.

/// One word of a `SandhiGrouping`: TypeScript's `number | readonly number[]`.
enum SandhiGroupingEntry: Hashable, Sendable {
    /// A word's syllable count.
    case word(Int)
    /// The syllable counts of the constituents a word divides into.
    case parts([Int])
}

/// How the syllables group, for sandhi to read.
///
/// One entry per word: its syllable count, or the counts of the constituents
/// it divides into. 老板 很 好 is `[2, 1, 1]` and 纸老虎 is `[[1, 2]]`.
typealias SandhiGrouping = [SandhiGroupingEntry]

/// Where sandhi may apply, as the index of the syllable that would lower. The
/// three lists are the three passes third-tone sandhi makes.
struct SandhiJunctions: Hashable, Sendable {
    /// Inside a constituent.
    let inner: [Int]
    /// Between the constituents of a word.
    let parts: [Int]
    /// Between a single-syllable word and the word after it.
    let words: [Int]
}

/// The syllable counts one grouping entry holds, as a flat list of its parts.
private func partsOf(_ word: SandhiGroupingEntry) -> [Int] {
    switch word {
    case .word(let size):
        return [size]
    case .parts(let parts):
        return parts
    }
}

/// Read a grouping as the junctions it puts in the syllable array.
///
/// The whole array is one undivided word where no grouping is given, or where
/// the one given does not account for exactly the syllables there are.
func junctionsOf(_ length: Int, _ grouping: SandhiGrouping? = nil) -> SandhiJunctions {
    let undivided = SandhiJunctions(
        inner: Array(0..<Swift.max(length - 1, 0)),
        parts: [],
        words: []
    )
    guard let grouping else {
        return undivided
    }

    var inner: [Int] = []
    var parts: [Int] = []
    var words: [Int] = []
    var at = 0
    for (index, word) in grouping.enumerated() {
        let divisions = partsOf(word)
        let from = at
        for (division, size) in divisions.enumerated() {
            var step = 1
            while step < size {
                inner.append(at + step - 1)
                step += 1
            }
            at += size
            // The junction closing a word's last constituent is the one around
            // the word rather than one inside it.
            if division < divisions.count - 1 {
                parts.append(at - 1)
            }
        }
        if at - from == 1 && index < grouping.count - 1 {
            words.append(at - 1)
        }
    }
    return at == length ? SandhiJunctions(inner: inner, parts: parts, words: words) : undivided
}

/// Where a word of more than one syllable ends, as indices into the array.
///
/// Empty without a grouping, and for a grouping that does not fit. A
/// one-syllable word is deliberately not an ending: 一 on its own counts the
/// word after it.
func endingsOf(_ length: Int, _ grouping: SandhiGrouping? = nil) -> Set<Int> {
    var endings = Set<Int>()
    guard let grouping else {
        return endings
    }

    var at = 0
    for word in grouping {
        let size = partsOf(word).reduce(0) { total, part in total + part }
        at += size
        if size > 1 {
            endings.insert(at - 1)
        }
    }
    return at == length ? endings : Set()
}
