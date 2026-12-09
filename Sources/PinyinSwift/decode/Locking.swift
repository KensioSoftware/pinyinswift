// The port of pinyinjs's src/decode/locking.ts.

/// A reading of a stretch of a run: one syllable over one character, or a
/// word's whole reading where it does not line up with its characters.
protocol ReadingUnitShape: Sendable {
    var from: Int { get }
    var to: Int { get }
    var reading: [Syllable] { get }
}

struct ReadingUnit: ReadingUnitShape, Hashable {
    let from: Int
    let to: Int
    let reading: [Syllable]
}

/// The readings every candidate agrees on, by position.
struct ReadingProjection: Sendable {
    let locked: [ReadingUnit?]
    let lockedPositions: Int
    let positions: Int
}

/// A key naming a unit by its span and its reading.
func unitKey(_ unit: some ReadingUnitShape) -> String {
    let written = unit.reading.map { writeSyllable($0) }.joined(separator: " ")
    return "\(unit.from):\(unit.to):\(written)"
}

/// The units an edge claims.
func unitsOf(_ edge: LatticeEdge) -> [ReadingUnit] {
    if edge.reading.count != edge.to - edge.from {
        return [ReadingUnit(from: edge.from, to: edge.to, reading: edge.reading)]
    }
    return edge.reading.enumerated().map { offset, syllable in
        ReadingUnit(from: edge.from + offset, to: edge.from + offset + 1, reading: [syllable])
    }
}

/// Lock every position that only one reading claims.
func projectReadings(_ lattice: Lattice) -> ReadingProjection {
    let positions = lattice.characters.count
    var claims = [Set<String>](repeating: [], count: positions)
    var byKey: [String: ReadingUnit] = [:]

    for edge in allEdges(lattice) {
        for unit in unitsOf(edge) {
            let key = unitKey(unit)
            byKey[key] = unit
            for at in unit.from..<unit.to where at < positions {
                claims[at].insert(key)
            }
        }
    }

    let sole: [String?] = claims.map { $0.count == 1 ? $0.first! : nil }
    let locked: [ReadingUnit?] = sole.map { key in
        guard let key, let unit = byKey[key] else {
            return nil
        }
        for at in unit.from..<unit.to where sole[js: at] ?? nil != key {
            return nil
        }
        return unit
    }

    return ReadingProjection(
        locked: locked,
        lockedPositions: locked.count { $0 != nil },
        positions: positions
    )
}

/// Whether every position between two cuts is locked.
func isSettled(_ projection: ReadingProjection, _ from: Int, _ to: Int) -> Bool {
    for at in from..<max(from, to) where (projection.locked[js: at] ?? nil) == nil {
        return false
    }
    return true
}

/// The locked units between two cuts, in order.
func settledUnits(_ projection: ReadingProjection, _ from: Int, _ to: Int) -> [ReadingUnit] {
    var units: [ReadingUnit] = []
    var at = from
    while at < to {
        guard let unit = projection.locked[js: at] ?? nil else {
            break
        }
        units.append(unit)
        at = unit.to
    }
    return units
}
