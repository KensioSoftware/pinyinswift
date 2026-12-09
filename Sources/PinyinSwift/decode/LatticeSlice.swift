// The port of pinyinjs's src/decode/lattice-slice.ts.

/// The text either side of a run that its decode may read on into: a number
/// said in hanzi, such as the 三 of 3个.
struct DecodeContext: Sendable {
    let before: String
    let after: String
}

/// A run's lattice, built with any context around it, and where the run
/// itself lies in it.
struct RunLattice: Sendable {
    let lattice: Lattice
    let at: Int
    let to: Int
}

/// Whether an edge whose reading does not line up with its characters
/// crosses a position.
func isJoinedAt(_ lattice: Lattice, _ at: Int) -> Bool {
    allEdges(lattice).contains { edge in
        edge.from < at && edge.to > at && edge.reading.count != edge.to - edge.from
    }
}

/// Build a run's lattice with its context, dropping a side of the context
/// where a joined reading would cross into the run.
func runLattice(
    _ dictionary: PinyinDictionary,
    _ run: String,
    _ rules: [EdgeRule],
    _ context: DecodeContext,
    _ hints: ResolvedHints?
) -> RunLattice {
    let length = characterCount(run)
    func build(_ before: String, _ after: String) -> RunLattice {
        let at = characterCount(before)
        return RunLattice(
            lattice: ruledLattice(
                dictionary,
                before + run + after,
                rules,
                hints.map { shiftHints($0, at) }
            ),
            at: at,
            to: at + length
        )
    }

    let held = build(context.before, context.after)
    let isLeadJoined = !context.before.isEmpty && isJoinedAt(held.lattice, held.at)
    let isTailJoined = !context.after.isEmpty && isJoinedAt(held.lattice, held.to)
    if !isLeadJoined && !isTailJoined {
        return held
    }
    return build(isLeadJoined ? "" : context.before, isTailJoined ? "" : context.after)
}
