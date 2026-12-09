// The port of pinyinjs's src/decode/hint-lattice.ts.

/// What a hint costs, which is nothing: a hint competes on its reading alone.
private let hintCost: Double = 0

/// Hints with their positions moved, for a run decoded with context in front.
func shiftHints(_ hints: ResolvedHints, _ by: Int) -> ResolvedHints {
    ResolvedHints(
        words: hints.words,
        at: OrderedMap(hints.at.entries.map { ($0.key + by, $0.value) })
    )
}

/// The positional hints inside one run, counted from its start.
func hintsWithin(_ hints: ResolvedHints, _ from: Int, _ length: Int) -> ResolvedHints {
    var at = OrderedMap<Int, Syllable>()
    for (position, syllable) in hints.at.entries where position >= from && position < from + length
    {
        at[position - from] = syllable
    }
    return ResolvedHints(words: hints.words, at: at)
}

/// Whether a word hint's characters stand at a position.
func matchesAt(_ hint: WordHint, _ characters: [String], _ at: Int) -> Bool {
    hint.characters.enumerated().allSatisfy { index, character in
        characters[js: at + index] == character
    }
}

/// Rewrite a lattice's readings to the hints.
func applyHints(_ lattice: Lattice, _ hints: ResolvedHints) -> Lattice {
    let characters = lattice.characters

    func wordAt(_ at: Int) -> (hint: WordHint, held: Int)? {
        for hint in hints.words where hint.reading.count == hint.characters.count {
            for held in 0..<hint.characters.count
            where at - held >= 0 && matchesAt(hint, characters, at - held) {
                return (hint, held)
            }
        }
        return nil
    }

    func rewrite(_ edge: LatticeEdge) -> LatticeEdge {
        let span = edge.to - edge.from
        let exact = hints.words.first {
            $0.characters.count == span && matchesAt($0, characters, edge.from)
        }
        var reading = exact?.reading ?? edge.reading
        var isChanged = exact != nil

        if reading.count == span {
            isChanged = true
            reading = reading.enumerated().map { index, syllable in
                let at = edge.from + index
                if let positional = hints.at[at] {
                    return positional
                }
                if span > 1 {
                    return syllable
                }
                guard let found = wordAt(at) else {
                    return syllable
                }
                return found.hint.reading[js: found.held] ?? syllable
            }
        }
        return isChanged ? edge.with(reading: reading) : edge
    }

    return Lattice(
        characters: characters,
        edges: lattice.edges.enumerated().map { at, edges in
            let rewritten = edges.map(rewrite)
            let spanning = hints.words.first { hint in
                hint.reading.count != hint.characters.count
                    && matchesAt(hint, characters, at)
                    && !rewritten.contains { $0.to == at + hint.characters.count }
            }
            guard let spanning else {
                return rewritten
            }
            return rewritten + [
                LatticeEdge(
                    from: at,
                    to: at + spanning.characters.count,
                    text: spanning.characters.joined(),
                    reading: spanning.reading,
                    cost: hintCost,
                    readingCost: hintCost + readingCharge,
                    isProperNoun: false,
                    partOfSpeech: "",
                    isKnown: false
                )
            ]
        }
    )
}
