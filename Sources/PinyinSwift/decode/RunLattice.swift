// The port of pinyinjs's src/decode/run-lattice.ts.

/// Divide decoded units into words at the boundaries that fall between units.
func groupUnits<Unit: ReadingUnitShape>(_ units: [Unit], _ boundaries: [Int]) -> [[Unit]] {
    let starts = Set(units.map(\.from))
    let kept = Set(boundaries.filter { starts.contains($0) })
    var groups: [[Unit]] = []
    var held: [Unit] = []
    for unit in units {
        if kept.contains(unit.from) && !held.isEmpty {
            groups.append(held)
            held = []
        }
        held.append(unit)
    }
    if !held.isEmpty {
        groups.append(held)
    }
    return groups
}

/// The word a group of units reads.
func wordFrom(
    _ dictionary: PinyinDictionary,
    _ lattice: Lattice,
    _ group: [some ReadingUnitShape]
) -> DecodedWord {
    guard let first = group.first, let last = group.last else {
        preconditionFailure("a word must cover at least one reading unit")
    }
    let text = lattice.characters.jsSlice(first.from, last.to).joined()
    let entry = dictionary.lookup(text)
    return DecodedWord(
        text: text,
        reading: group.flatMap(\.reading),
        isProperNoun: entry?.isProperNoun ?? false,
        partOfSpeech: entry?.partOfSpeech ?? "",
        isKnown: entry != nil
    )
}

/// Build a run's lattice and apply the rules to it.
func ruledLattice(
    _ dictionary: PinyinDictionary,
    _ run: String,
    _ rules: [EdgeRule],
    _ hints: ResolvedHints?
) -> Lattice {
    applyEdgeRules(buildLattice(dictionary, run, hints), dictionary, rules)
}

/// The run's own units, divided into words.
func runGroups<Unit: ReadingUnitShape>(_ held: RunLattice, _ units: [Unit]) -> [[Unit]] {
    groupUnits(
        units.filter { $0.from >= held.at && $0.to <= held.to },
        decodeSpacing(held.lattice).filter { $0 >= held.at && $0 < held.to }
    )
}
