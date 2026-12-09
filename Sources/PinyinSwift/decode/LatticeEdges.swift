// The port of pinyinjs's src/decode/lattice-edges.ts.

/// The dictionary words starting at a position, as edges.
func wordEdgesAt(
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ at: Int
) -> [LatticeEdge] {
    var edges: [LatticeEdge] = []
    var candidate = ""
    var length = 0
    while length < longestWord && at + length < characters.count {
        defer { length += 1 }
        candidate += characters[at + length]
        if !dictionary.hasPrefix(candidate) {
            break
        }
        guard length > 0, let entry = dictionary.lookup(candidate) else {
            continue
        }
        edges.append(
            LatticeEdge(
                from: at,
                to: at + length + 1,
                text: candidate,
                reading: entry.reading,
                cost: entry.cost,
                readingCost: entry.cost + readingCharge,
                isProperNoun: entry.isProperNoun,
                partOfSpeech: entry.partOfSpeech,
                isKnown: true
            ))
    }
    return edges
}

/// Every reading of the character at a position, as edges, or one unknown
/// edge for a character the dictionary does not hold.
func characterEdgesAt(
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ at: Int
) -> [LatticeEdge] {
    let character = characters[js: at] ?? ""
    guard let entry = dictionary.lookup(character) else {
        return [
            LatticeEdge(
                from: at,
                to: at + 1,
                text: character,
                reading: [],
                cost: unknownCost,
                readingCost: unknownCost + readingCharge,
                isProperNoun: false,
                partOfSpeech: "",
                isKnown: false
            )
        ]
    }
    return dictionary.readingsOf(character).enumerated().map { rank, reading in
        LatticeEdge(
            from: at,
            to: at + 1,
            text: character,
            reading: reading,
            cost: entry.cost + Double(rank) * alternatePenalty,
            readingCost: entry.cost + Double(rank) * alternatePenalty + readingCharge,
            isProperNoun: entry.isProperNoun,
            partOfSpeech: entry.partOfSpeech,
            isKnown: true
        )
    }
}
