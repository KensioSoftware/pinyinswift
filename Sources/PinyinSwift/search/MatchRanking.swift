// The port of pinyinjs's src/search/match-ranking.ts.

/// What a query matched, and how well.
public struct PinyinMatch: Hashable, Sendable {
    /// The stretches of the haystack the query spelled, in order.
    ///
    /// Usually one. A query that ran over something with no reading of its
    /// own matches in more than one: `bjdx` over 北京·大学 is two ranges with
    /// the separator left out.
    public let ranges: [MatchRange]
    /// How good the match is, where higher is better.
    ///
    /// Comparable between haystacks matched by the same query, and not across
    /// queries. It is not a probability.
    public let score: Double

    public init(ranges: [MatchRange], score: Double) {
        self.ranges = ranges
        self.score = score
    }
}

/// The share of a match written the way the text is actually read.
///
/// Asked of what the query wrote: whether the reading the decoder settled on
/// could have taken the same stretch of the query.
private func agreementOf(
    _ query: [UInt16], _ steps: [Step], _ preferred: [Int: Syllable]
)
    -> Double
{
    var comparable = 0
    var agreeing = 0
    for step in steps {
        guard step.isRead, let settled = preferred[step.at] else {
            continue
        }
        comparable += 1
        let written = readQueryChunks(query, step.from, settled)
        if written.contains(where: { $0.next == step.next }) {
            agreeing += 1
        }
    }
    return comparable == 0 ? 0 : Double(agreeing) / Double(comparable)
}

/// The best of the paths a query read, or `nil` where it read none.
func bestMatch(
    _ dictionary: PinyinDictionary,
    _ haystack: String,
    _ query: [UInt16],
    _ found: [Path]
) -> PinyinMatch? {
    let context = contextOf(dictionary, haystack)
    var best: PinyinMatch?
    for path in found {
        let ranges = rangesOf(path.steps)
        guard let first = ranges.first else {
            continue
        }
        let start = first.at
        let score =
            contextReading * agreementOf(query, path.steps, context.preferred)
            + (context.wordStarts.contains(start) ? wordStart : 0)
            + earliness / Double(1 + start)
        // Strictly better, so that two matches worth the same keep the earlier.
        if best == nil || score > best!.score {
            best = PinyinMatch(ranges: ranges, score: score)
        }
    }
    return best
}
