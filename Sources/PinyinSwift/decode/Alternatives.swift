// The port of pinyinjs's src/decode/alternatives.ts.

/// The rejected claims overlapping a unit, cheapest first, priced over the
/// best path.
func alternativesTo(_ stretch: ScoredStretch, _ unit: ReadingUnit) -> [ReadingAlternative] {
    let key = unitKey(unit)
    return stretch.claims.orderedValues
        .filter { claim in
            unitKey(claim.unit) != key && claim.unit.from < unit.to && unit.from < claim.unit.to
        }
        .map { claim in
            ReadingAlternative(
                from: claim.unit.from,
                to: claim.unit.to,
                reading: claim.unit.reading,
                cost: claim.cost - stretch.best
            )
        }
        .stableSorted { $0.cost - $1.cost < 0 }
}

/// Decode a stretch and score each unit of the result.
func scoreStretch(
    _ lattice: Lattice,
    _ projection: ReadingProjection,
    _ from: Int,
    _ to: Int
) -> [ScoredUnit] {
    let stretch = scoreClaims(lattice, from, to, readingCost)
    return shortestPath(lattice, from, to, readingCost)
        .flatMap(unitsOf)
        .map { unit in
            ScoredUnit(
                from: unit.from,
                to: unit.to,
                reading: unit.reading,
                isLocked: (projection.locked[js: unit.from] ?? nil) != nil,
                alternatives: alternativesTo(stretch, unit)
            )
        }
}
