// The port of pinyinjs's src/decode/lattice-decode.ts.

/// Decode a lattice's readings: the locked stretches as they are, and the
/// rest by the cheapest path through them.
func decodeReadings(_ lattice: Lattice, _ projection: ReadingProjection) -> [ReadingUnit] {
    let cuts = cutPoints(lattice)
    var units: [ReadingUnit] = []
    for (index, from) in cuts.enumerated() {
        guard let to = cuts[js: index + 1] else {
            break
        }
        if isSettled(projection, from, to) {
            units += settledUnits(projection, from, to)
            continue
        }
        for edge in shortestPath(lattice, from, to, readingCost) {
            units += unitsOf(edge)
        }
    }
    return units
}

/// Where the words of a run start, by the cheapest division into words.
func decodeSpacing(_ lattice: Lattice) -> [Int] {
    shortestPath(lattice, 0, lattice.characters.count, spacingCost).map(\.from)
}
