// The port of pinyinjs's src/decode/confidence.ts.

/// A reading unit with how settled it was.
struct ScoredUnit: ReadingUnitShape {
    let from: Int
    let to: Int
    let reading: [Syllable]
    let isLocked: Bool
    let alternatives: [ReadingAlternative]
}

/// Whether a rival reading came close enough that the decode was guessing.
func isUncertain(_ confidence: ReadingConfidence) -> Bool {
    (confidence.alternatives.first?.cost ?? .infinity) < readingCharge
}

/// Decode a lattice's readings and score each one.
func scoreReadings(_ lattice: Lattice, _ projection: ReadingProjection) -> [ScoredUnit] {
    let cuts = cutPoints(lattice)
    var units: [ScoredUnit] = []
    for (index, from) in cuts.enumerated() {
        guard let to = cuts[js: index + 1] else {
            break
        }
        if isSettled(projection, from, to) {
            units += settledUnits(projection, from, to).map {
                ScoredUnit(
                    from: $0.from, to: $0.to, reading: $0.reading, isLocked: true, alternatives: [])
            }
            continue
        }
        units += scoreStretch(lattice, projection, from, to)
    }
    return units
}
