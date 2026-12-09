// The port of pinyinjs's src/decode/viterbi.ts.

/// What an edge costs to choose.
typealias CostOf = @Sendable (LatticeEdge) -> Double

/// The cost that decides how a run divides into words.
let spacingCost: CostOf = { $0.cost }

/// The cost that decides how a run is read.
let readingCost: CostOf = { $0.readingCost }

/// The cheapest path from one position to another, as its edges in order.
///
/// Ties keep the edge that reached a position first.
func shortestPath(
    _ lattice: Lattice,
    _ from: Int,
    _ to: Int,
    _ costOf: CostOf
) -> [LatticeEdge] {
    var totals = [Double](repeating: .infinity, count: to - from + 1)
    var arrivals = [LatticeEdge?](repeating: nil, count: to - from + 1)
    totals[0] = 0

    for at in from..<max(from, to) {
        let sofar = totals[at - from]
        for edge in lattice.edges[js: at] ?? [] {
            let total = sofar + costOf(edge)
            if edge.to <= to && total < totals[edge.to - from] {
                totals[edge.to - from] = total
                arrivals[edge.to - from] = edge
            }
        }
    }

    var path: [LatticeEdge] = []
    var at = to
    while at > from {
        guard let edge = arrivals[at - from] else {
            break
        }
        path.append(edge)
        at = edge.from
    }
    return path.reversed()
}
