// The port of pinyinjs's src/search/reverse-index-groups.ts.

/// The layout the fill and rank passes are written against.
struct GroupLayout: Sendable {
    /// The reading keys in `KeyIndex` order, as one newline-separated blob of
    /// UTF-16 code units.
    var keys: [UInt16]
    /// How many groups there are, one per reading key.
    var groups: Int
    /// Where each group begins, with one past the end on the tail.
    var starts: [UInt32]
    /// Which group each reading is, by the number the counting pass gave it.
    var slots: [Int]
    /// The largest group, which is how big the ranking scratch must be.
    var widest: Int
    /// Where the fill pass has got to within each group.
    var cursors: [UInt32]
    /// The postings themselves, empty until the fill pass runs.
    var postings: [UInt32]

    /// A layout with nothing in it, before the ordering pass has run.
    static let empty = GroupLayout(
        keys: [], groups: 0, starts: [0], slots: [], widest: 0, cursors: [], postings: [])
}

/// A key's UTF-16 code units.
private func utf16Units(_ bytes: ArraySlice<UInt8>) -> [UInt16] {
    if bytes.allSatisfy({ $0 < 0x80 }) {
        return bytes.map(UInt16.init)
    }
    return Array(String(decoding: bytes, as: UTF8.self).utf16)
}

/// Sort the reading keys and lay out where each group's postings go.
///
/// The keys arrive as UTF-8 and are sorted in UTF-16 order, the order
/// `KeyIndex` searches in. The two orders differ only between a scalar above
/// U+FFFF and one from U+E000 to U+FFFF, whose UTF-8 lead bytes are EE to
/// F4, so the bytes are compared directly where no key holds one.
@inline(never)
func layOutGroups(_ table: ReadingKeyTable) -> GroupLayout {
    let count = table.count
    let order: [Int]
    if table.pool.allSatisfy({ $0 < 0xEE }) {
        order = (0..<count).sorted {
            table.bytes($0).lexicographicallyPrecedes(table.bytes($1))
        }
    } else {
        let units = (0..<count).map { utf16Units(table.bytes($0)) }
        order = (0..<count).sorted { units[$0].lexicographicallyPrecedes(units[$1]) }
    }
    var keys: [UInt16] = []
    keys.reserveCapacity(table.pool.count + count)
    var starts = [UInt32](repeating: 0, count: count + 1)
    var slots = [Int](repeating: 0, count: count)
    var running = 0
    var widest = 0
    for (group, reading) in order.enumerated() {
        if group > 0 {
            keys.append(0x0A)
        }
        keys += utf16Units(table.bytes(reading))
        slots[reading] = group
        starts[group] = UInt32(running)
        running += table.counts[reading]
        widest = max(widest, table.counts[reading])
    }
    starts[count] = UInt32(running)
    return GroupLayout(
        keys: keys,
        groups: count,
        starts: starts,
        slots: slots,
        widest: widest,
        cursors: Array(starts[0..<count]),
        postings: [UInt32](repeating: 0, count: running)
    )
}

/// Sorts groups likeliest-first, by a counting sort on the frequency bucket.
/// Stable, so words in the same bucket keep the dictionary's order.
///
/// Holds the scratch and tally arrays, so ranking every group allocates twice
/// rather than twice per group.
struct GroupRanker {
    private var scratch: [UInt32]
    private var tally: [UInt32]

    /// A ranker for groups of up to `widest` postings.
    init(widest: Int) {
        scratch = [UInt32](repeating: 0, count: widest)
        tally = [UInt32](repeating: 0, count: frequencyBuckets)
    }

    /// Sort the postings from `from` up to `to` likeliest-first.
    @inline(never)
    mutating func rank(
        _ postings: inout [UInt32],
        _ from: Int,
        _ to: Int,
        _ rankOf: (Int) -> Int
    ) {
        for bucket in tally.indices {
            tally[bucket] = 0
        }
        for cursor in from..<to {
            let position = postings[cursor]
            scratch[cursor - from] = position
            tally[rankOf(Int(position))] += 1
        }
        var running = UInt32(from)
        for bucket in tally.indices {
            let held = tally[bucket]
            tally[bucket] = running
            running += held
        }
        for cursor in 0..<(to - from) {
            let position = scratch[cursor]
            let bucket = rankOf(Int(position))
            postings[Int(tally[bucket])] = position
            tally[bucket] += 1
        }
    }
}
