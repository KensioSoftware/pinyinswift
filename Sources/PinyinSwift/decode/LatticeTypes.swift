// The port of pinyinjs's src/decode/lattice-types.ts.

/// One candidate reading of a stretch of a run: an edge from one position to
/// another.
///
/// A class rather than a struct because pinyinjs tells edges apart by
/// identity. Two edges can agree on every field and still be two candidates,
/// and a rule's verdict belongs to the one it was given.
final class LatticeEdge: Hashable, Sendable {
    let from: Int
    let to: Int
    let text: String
    let reading: [Syllable]
    let cost: Double
    let readingCost: Double
    let isProperNoun: Bool
    let partOfSpeech: String
    let isKnown: Bool

    init(
        from: Int,
        to: Int,
        text: String,
        reading: [Syllable],
        cost: Double,
        readingCost: Double,
        isProperNoun: Bool,
        partOfSpeech: String,
        isKnown: Bool
    ) {
        self.from = from
        self.to = to
        self.text = text
        self.reading = reading
        self.cost = cost
        self.readingCost = readingCost
        self.isProperNoun = isProperNoun
        self.partOfSpeech = partOfSpeech
        self.isKnown = isKnown
    }

    /// A copy with another reading, as `{ ...edge, reading }` makes one.
    func with(reading: [Syllable]) -> LatticeEdge {
        LatticeEdge(
            from: from, to: to, text: text, reading: reading, cost: cost,
            readingCost: readingCost, isProperNoun: isProperNoun,
            partOfSpeech: partOfSpeech, isKnown: isKnown)
    }

    static func == (left: LatticeEdge, right: LatticeEdge) -> Bool {
        left === right
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}

/// Every candidate edge of a run, grouped by the position each starts at.
struct Lattice: Sendable {
    let characters: [String]
    let edges: [[LatticeEdge]]
}

/// The longest word the lattice looks for, in characters.
let longestWord = 16

/// What each alternate reading of a character costs over the one before it.
let alternatePenalty: Double = 1

/// What choosing a reading costs over the word's own cost.
let readingCharge: Double = 6

/// The cost of a character the dictionary does not hold.
let unknownCost: Double = 32
