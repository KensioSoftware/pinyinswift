// The port of pinyinjs's src/decode/lattice.ts.

/// Build the lattice of a run: every dictionary word starting at each
/// position, and every reading of the character there.
func buildLattice(
    _ dictionary: PinyinDictionary,
    _ run: String,
    _ hints: ResolvedHints? = nil
) -> Lattice {
    let characters = toCharacters(run)
    var edges: [[LatticeEdge]] = []
    for at in 0..<characters.count {
        edges.append(
            wordEdgesAt(dictionary, characters, at) + characterEdgesAt(dictionary, characters, at))
    }
    let lattice = Lattice(characters: characters, edges: edges)
    guard let hints else {
        return lattice
    }
    return applyHints(lattice, hints)
}

/// Every edge of a lattice, in position order.
func allEdges(_ lattice: Lattice) -> [LatticeEdge] {
    lattice.edges.flatMap { $0 }
}

/// The positions no edge crosses, which divide a run into stretches that can
/// be decoded apart.
func cutPoints(_ lattice: Lattice) -> [Int] {
    let length = lattice.characters.count
    var crossings = [Int](repeating: 0, count: length + 2)
    for edge in allEdges(lattice) {
        crossings[edge.from + 1] += 1
        crossings[edge.to] -= 1
    }
    var cuts: [Int] = []
    var spanning = 0
    for at in 0...length {
        spanning += crossings[at]
        if spanning == 0 {
            cuts.append(at)
        }
    }
    return cuts
}
