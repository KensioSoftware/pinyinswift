// The port of pinyinjs's src/search/match-scoring.ts.

/// A stretch of the haystack the query spelled out.
public struct MatchRange: Hashable, Sendable {
    /// Where it starts, in Unicode scalars from the start of the haystack.
    public let at: Int
    /// How many characters it covers.
    public let length: Int

    public init(at: Int, length: Int) {
        self.at = at
        self.length = length
    }
}

/// What a match scores for reading its characters the way the text reads
/// them, weighted by the share of matched characters that agree.
let contextReading: Double = 4

/// What a match scores for starting where a word starts.
let wordStart: Double = 2

/// What a match at the very start of the haystack scores, decaying with
/// position. A tie-break, smaller than ``wordStart``.
let earliness: Double = 1

/// What one character scores for being written out in full rather than
/// initialled. Only used to choose between ways of reading one query.
let spelledOut: Double = 1

/// What one step down a character's reading list costs.
let rareReading: Double = 2

/// What crossing one character with no reading costs.
let crossed: Double = 0.5

/// One character a match read.
///
/// pinyinjs also records a step for each character a match crosses. Nothing
/// reads those steps, so this port records only the characters read.
struct Step: Sendable {
    let at: Int
    /// Where in the query this character's spelling starts.
    let from: Int
    /// Where the query has been read up to once it is taken.
    let next: Int
}

/// One step of a path and the steps after it.
///
/// Paths that continue the same way share their tails, so remembering the
/// best path from every position costs one node per position.
final class StepNode: Sendable {
    let step: Step
    let next: StepNode?

    init(_ step: Step, _ next: StepNode?) {
        self.step = step
        self.next = next
    }
}

/// One way of reading a query over a stretch of the haystack.
struct Path: Sendable {
    /// The first step, or `nil` for a path with none.
    let head: StepNode?
    /// What choosing this way of reading it is worth; see ``spelledOut``.
    let score: Double

    /// The steps in order.
    var steps: [Step] {
        var steps: [Step] = []
        var node = head
        while let current = node {
            steps.append(current.step)
            node = current.next
        }
        return steps
    }

    /// This path with a step in front of it, and another score.
    func prepending(_ step: Step, score: Double) -> Path {
        Path(head: StepNode(step, head), score: score)
    }
}

/// The query having been read to its end, with nothing left to account for.
let completePath = Path(head: nil, score: 0)

/// One reading a character can be matched by, and how much it covers.
struct Candidate: Sendable {
    let reading: [Syllable]
    /// How far down the character's list of readings it is.
    let rank: Int
    /// How many characters it reads: two only for 儿化.
    let characters: Int
}

/// What the decoder made of the haystack, for ranking rather than matching.
struct MatchContext: Sendable {
    /// The reading the decoder settled on for each character, by position.
    /// A syllable covering two characters (儿化) is recorded against both.
    let preferred: [Int: Syllable]
    /// Where each of the decoder's words starts, in code points.
    let wordStarts: Set<Int>
}

/// The steps of a match, gathered into the stretches they cover.
func rangesOf(_ steps: [Step]) -> [MatchRange] {
    var ranges: [MatchRange] = []
    for step in steps {
        if let last = ranges.last, last.at + last.length == step.at {
            ranges[ranges.count - 1] = MatchRange(at: last.at, length: last.length + 1)
            continue
        }
        ranges.append(MatchRange(at: step.at, length: 1))
    }
    return ranges
}

/// Ask the decoder what the haystack says: the reading it settled on for
/// each character, and where its words start.
///
/// Worked out only once a match is known to exist, because it decodes the
/// whole text.
func contextOf(_ dictionary: PinyinDictionary, _ haystack: String) -> MatchContext {
    var preferred: [Int: Syllable] = [:]
    var wordStarts = Set<Int>()
    for word in dictionary.segment(haystack) where !word.reading.isEmpty {
        wordStarts.insert(word.at)
        // `sourcesOf` names the whole word and then nothing where it cannot
        // align the syllables, which is dropped rather than guessed.
        let sources = sourcesOf(word.text, word.reading).compactMap { $0 }
        if sources.count != word.reading.count {
            continue
        }
        var at = word.at
        for (index, source) in sources.enumerated() {
            for _ in toCharacters(source) {
                preferred[at] = word.reading[index]
                at += 1
            }
        }
    }
    return MatchContext(preferred: preferred, wordStarts: wordStarts)
}
