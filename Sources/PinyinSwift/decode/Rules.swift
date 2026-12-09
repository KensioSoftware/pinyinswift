// The port of pinyinjs's src/decode/rules.ts.

/// What a rule can say about one edge.
///
/// `forbid` takes the edge out of the lattice. `force` takes every rival out:
/// every other edge covering exactly the same characters.
enum EdgeVerdict: Sendable {
    case keep
    case forbid
    case force
}

/// What a rule is given to judge an edge by.
struct EdgeContext: Sendable {
    let dictionary: PinyinDictionary
    /// The characters of the whole run.
    let characters: [String]
    let edge: LatticeEdge
}

/// One typed rule over the lattice's edges.
struct EdgeRule: Sendable {
    let name: String
    let verdictFor: @Sendable (EdgeContext) -> EdgeVerdict
}

/// Whether every position can still be left, and the end still reached.
private func isTraversable(_ lattice: Lattice) -> Bool {
    let length = lattice.characters.count
    var reaches = [Bool](repeating: false, count: length + 1)
    reaches[length] = true
    var at = length - 1
    while at >= 0 {
        reaches[at] = (lattice.edges[js: at] ?? []).contains { reaches[js: $0.to] ?? false }
        at -= 1
    }
    return reaches[js: 0] ?? false
}

/// The verdict the first rule with an opinion gives an edge.
private func verdictFor(_ rules: [EdgeRule], _ context: EdgeContext) -> EdgeVerdict {
    for rule in rules {
        let verdict = rule.verdictFor(context)
        if verdict != .keep {
            return verdict
        }
    }
    return .keep
}

/// Forbid every edge a forced one covers the same characters as.
private func forbidRivals(
    _ edges: [LatticeEdge],
    _ forced: Set<LatticeEdge>,
    _ forbidden: inout Set<LatticeEdge>
) {
    let settled = Set(edges.filter { forced.contains($0) }.map(\.to))
    for rival in edges where settled.contains(rival.to) && !forced.contains(rival) {
        forbidden.insert(rival)
    }
}

/// Apply the rules to a lattice, returning the lattice they leave.
///
/// The lattice is returned unchanged if the rules would leave the run with no
/// path through it.
func applyEdgeRules(
    _ lattice: Lattice,
    _ dictionary: PinyinDictionary,
    _ rules: [EdgeRule]
) -> Lattice {
    if rules.isEmpty {
        return lattice
    }
    var forbidden = Set<LatticeEdge>()
    var forced = Set<LatticeEdge>()

    for edges in lattice.edges {
        for edge in edges {
            let verdict = verdictFor(
                rules,
                EdgeContext(dictionary: dictionary, characters: lattice.characters, edge: edge)
            )
            if verdict == .forbid {
                forbidden.insert(edge)
            } else if verdict == .force {
                forced.insert(edge)
            }
        }
    }

    for edges in lattice.edges {
        forbidRivals(edges, forced, &forbidden)
    }

    if forbidden.isEmpty {
        return lattice
    }
    let ruled = Lattice(
        characters: lattice.characters,
        edges: lattice.edges.map { $0.filter { !forbidden.contains($0) } }
    )
    return isTraversable(ruled) ? ruled : lattice
}
