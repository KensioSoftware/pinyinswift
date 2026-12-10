// The port of the cursor half of pinyinjs's
// src/dictionary/dictionary-readings.ts, reduced to the reading keys the
// reverse index is built from.

/// Every key's reading key, in key order, read from the entry bytes.
///
/// Most keys store no reading and mean "the characters' default readings, in
/// order", so the cursor holds the folded default reading of every
/// one-character key. Build what needs it, use it, and let it go.
///
/// pinyinjs hands out each reading as a string and folds it with
/// `readingKey`. Folding drops the spaces that join a derived reading, so the
/// key of a derived reading is the characters' folded defaults run together,
/// and this cursor folds the bytes directly.
struct DictionaryReadings: Sendable {
    private let index: KeyIndex
    private let lines: EntryLines
    /// The folded default readings of the one-character keys, run together.
    private let pool: [UInt8]
    /// Where each Basic Multilingual Plane character's folded default sits in
    /// ``pool``, by scalar value. An empty range where it has none.
    private let plane: [Range<UInt32>]
    /// The same for the characters above U+FFFF.
    private let beyond: [UInt32: Range<UInt32>]

    init(_ index: KeyIndex, _ lines: EntryLines) {
        var pool: [UInt8] = []
        var plane = [Range<UInt32>](repeating: 0..<0, count: 0x10000)
        var beyond: [UInt32: Range<UInt32>] = [:]
        for at in 0..<index.size {
            var scalars: [UInt32] = []
            index.forEachScalar(at: at) { scalar in
                scalars.append(scalar)
                return scalars.count < 2
            }
            guard scalars.count == 1 else {
                continue
            }
            let reading = lines.readingColumnBytes(at)
            if !reading.isEmpty {
                let start = UInt32(pool.count)
                foldReadingBytes(reading, into: &pool)
                let range = start..<UInt32(pool.count)
                if scalars[0] < 0x10000 {
                    plane[Int(scalars[0])] = range
                } else {
                    beyond[scalars[0]] = range
                }
            }
        }
        self.index = index
        self.lines = lines
        self.pool = pool
        self.plane = plane
        self.beyond = beyond
    }

    /// How many positions there are, which is the dictionary's own size.
    var size: Int {
        index.size
    }

    /// Write the reading key at a position as UTF-8 into `key`, which is
    /// emptied first: `readingKey(readingAt(at))` in pinyinjs. Left empty
    /// where the position is out of range, or where a character the word is
    /// written with has no default reading.
    func readingKeyAt(_ at: Int, into key: inout [UInt8]) {
        key.removeAll(keepingCapacity: true)
        let stored = lines.readingColumnBytes(at)
        if !stored.isEmpty {
            foldReadingBytes(stored, into: &key)
            return
        }
        var isComplete = true
        index.forEachScalar(at: at) { scalar in
            let range = scalar < 0x10000 ? plane[Int(scalar)] : (beyond[scalar] ?? 0..<0)
            // A stored reading never folds to nothing, so an empty range is a
            // character with no default.
            guard !range.isEmpty else {
                isComplete = false
                return false
            }
            key += pool[Int(range.lowerBound)..<Int(range.upperBound)]
            return true
        }
        if !isComplete {
            key.removeAll(keepingCapacity: true)
        }
    }
}

/// ``readingKey(_:)`` over UTF-8 bytes: drop the spaces and the digits 0 to
/// 5, and write ü as u.
func foldReadingBytes(_ reading: ArraySlice<UInt8>, into key: inout [UInt8]) {
    var at = reading.startIndex
    while at < reading.endIndex {
        let byte = reading[at]
        if byte == 0x20 || (0x30...0x35).contains(byte) {
            at += 1
            continue
        }
        // ü is C3 BC in UTF-8.
        if byte == 0xC3, at + 1 < reading.endIndex, reading[at + 1] == 0xBC {
            key.append(0x75)
            at += 2
            continue
        }
        key.append(byte)
        at += 1
    }
}
