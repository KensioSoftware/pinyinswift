// The port of pinyinjs's src/search/reverse-index-state.ts.

/// Everything the passes of a build share.
///
/// pinyinjs computes each position's reading key twice, once to count the
/// groups and once to fill them, so that it never holds every reading at
/// once. This port numbers each distinct key as the counting pass meets it
/// and keeps one number per position (4 bytes each), so the fill pass reads
/// the number back. Each piece is dropped once the pass that needs it is done.
struct ReverseIndexState: Sendable {
    /// Marks a position with no reading key.
    private static let noReading: Int32 = -1

    var pass = ReverseIndexPass.counting
    /// A dictionary position while counting and filling, a group while
    /// ranking.
    var at = 0
    /// The distinct reading keys, numbered, with how many words each has.
    private var table = ReadingKeyTable()
    /// The number of each position's reading key, or ``noReading``.
    private var readingOf: [Int32] = []
    /// Where the postings go, which the ordering pass settles.
    var layout = GroupLayout.empty

    /// The end of a slice of `positions` from `at`, without overflowing.
    private func end(_ size: Int, _ positions: Int) -> Int {
        positions >= size - at ? size : at + positions
    }

    /// Count how many words each reading has, so the postings can be one
    /// array.
    mutating func countPass(
        _ size: Int, _ keyAt: (Int, inout [UInt8]) -> Void, _ positions: Int
    ) {
        let end = end(size, positions)
        readingOf.reserveCapacity(size)
        var key: [UInt8] = []
        while at < end {
            keyAt(at, &key)
            readingOf.append(key.isEmpty ? Self.noReading : table.add(key))
            at += 1
        }
        if at >= size {
            pass = .ordering
        }
    }

    /// Lay the groups out, which is one step of its own because a sort cannot
    /// be resumed part way through.
    mutating func orderPass() {
        layout = layOutGroups(table)
        table = ReadingKeyTable()
        at = 0
        pass = .filling
    }

    /// Place each position in its reading's group.
    mutating func fillPass(_ size: Int, _ positions: Int) {
        let end = end(size, positions)
        while at < end {
            let reading = readingOf[at]
            if reading != Self.noReading {
                let group = layout.slots[Int(reading)]
                let cursor = layout.cursors[group]
                layout.postings[Int(cursor)] = UInt32(at)
                layout.cursors[group] = cursor + 1
            }
            at += 1
        }
        if at >= size {
            // The numbers, slots and cursors are the fill pass's own.
            readingOf = []
            layout.slots = []
            layout.cursors = []
            at = 0
            pass = .ranking
        }
    }

    /// Sort some groups likeliest-first, and say whether that was the last of
    /// them.
    mutating func rankPass(_ groups: Int, _ rankOf: (Int) -> Int) -> Bool {
        var scratch = [UInt32](repeating: 0, count: layout.widest)
        var tally = [UInt32](repeating: 0, count: frequencyBuckets)
        let end = end(layout.groups, groups)
        while at < end {
            rankGroup(
                &layout.postings,
                Int(layout.starts[at]),
                Int(layout.starts[at + 1]),
                &scratch,
                &tally,
                rankOf
            )
            at += 1
        }
        if at < layout.groups {
            return false
        }
        pass = .done
        return true
    }
}
