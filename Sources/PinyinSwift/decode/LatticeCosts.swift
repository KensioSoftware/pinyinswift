// The port of pinyinjs's src/decode/lattice-costs.ts.

/// The cheapest whole path through a stretch that makes a unit's claim.
struct ScoredClaim: Sendable {
    let unit: ReadingUnit
    let cost: Double
}

/// Every claim in a stretch with the cheapest path making it, and the
/// cheapest path of all.
struct ScoredStretch: Sendable {
    let claims: OrderedMap<String, ScoredClaim>
    let best: Double
}

/// The edges leaving a position.
func edgesAt(_ lattice: Lattice, _ at: Int) -> [LatticeEdge] {
    lattice.edges[js: at] ?? []
}

/// The edges lying wholly between two positions.
func edgesInside(_ lattice: Lattice, _ from: Int, _ to: Int) -> [LatticeEdge] {
    var inside: [LatticeEdge] = []
    for at in from..<max(from, to) {
        inside += edgesAt(lattice, at).filter { $0.to <= to }
    }
    return inside
}

/// The cheapest cost of reaching each position from the start of a stretch.
func forwardCosts(_ lattice: Lattice, _ from: Int, _ to: Int, _ costOf: CostOf) -> [Double] {
    var best = [Double](repeating: .infinity, count: to - from + 1)
    best[0] = 0
    for at in from..<max(from, to) {
        let sofar = best[at - from]
        for edge in edgesAt(lattice, at) where edge.to <= to {
            if sofar + costOf(edge) < best[edge.to - from] {
                best[edge.to - from] = sofar + costOf(edge)
            }
        }
    }
    return best
}

/// The cheapest cost of reaching the end of a stretch from each position.
func backwardCosts(_ lattice: Lattice, _ from: Int, _ to: Int, _ costOf: CostOf) -> [Double] {
    var best = [Double](repeating: .infinity, count: to - from + 1)
    best[to - from] = 0
    var at = to - 1
    while at >= from {
        var cheapest = Double.infinity
        for edge in edgesAt(lattice, at) where edge.to <= to {
            let onwards = best[edge.to - from]
            if costOf(edge) + onwards < cheapest {
                cheapest = costOf(edge) + onwards
            }
        }
        best[at - from] = cheapest
        at -= 1
    }
    return best
}

/// Score every claim in a stretch by the cheapest path making it.
func scoreClaims(_ lattice: Lattice, _ from: Int, _ to: Int, _ costOf: CostOf) -> ScoredStretch {
    let forward = forwardCosts(lattice, from, to, costOf)
    let backward = backwardCosts(lattice, from, to, costOf)
    var claims = OrderedMap<String, ScoredClaim>()

    for edge in edgesInside(lattice, from, to) {
        let through =
            (forward[js: edge.from - from] ?? .infinity) + costOf(edge)
            + (backward[js: edge.to - from] ?? .infinity)
        for unit in unitsOf(edge) {
            let key = unitKey(unit)
            if let held = claims[key], !(through < held.cost) {
                continue
            }
            claims[key] = ScoredClaim(unit: unit, cost: through)
        }
    }
    return ScoredStretch(claims: claims, best: forward[js: to - from] ?? .infinity)
}
