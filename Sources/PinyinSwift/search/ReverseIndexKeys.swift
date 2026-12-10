// Part of the port of pinyinjs's src/search/reverse-index-state.ts: the
// counting pass's table of reading keys.

/// The distinct reading keys a build has met, numbered in the order it met
/// them.
///
/// pinyinjs counts the keys in a `Map<string, number>`. Here the keys sit in
/// one byte pool, found through an open-addressed table of their numbers, so
/// the full tier's 201,430 keys cost a few megabytes rather than a heap
/// allocation each.
struct ReadingKeyTable: Sendable {
    /// Every key's UTF-8 bytes, run together.
    private(set) var pool: [UInt8] = []
    /// Where each key starts in ``pool``, with one past the end on the tail.
    private(set) var starts: [UInt32] = [0]
    /// How many positions each key was met at, by number.
    private(set) var counts: [Int] = []
    /// Key numbers by hash, `-1` where a slot is free. Its size is a power
    /// of two.
    private var slots = [Int32](repeating: -1, count: 1 << 10)

    /// How many distinct keys there are.
    var count: Int {
        counts.count
    }

    /// The bytes of the key with a number.
    func bytes(_ number: Int) -> ArraySlice<UInt8> {
        pool[Int(starts[number])..<Int(starts[number + 1])]
    }

    /// FNV-1a over a key's bytes.
    private static func hash(_ key: some Sequence<UInt8>) -> UInt64 {
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in key {
            hash = (hash ^ UInt64(byte)) &* 0x100_0000_01B3
        }
        return hash
    }

    /// Count one more position read as `key`, and return the key's number.
    mutating func add(_ key: [UInt8]) -> Int32 {
        let mask = slots.count - 1
        var slot = Int(truncatingIfNeeded: Self.hash(key)) & mask
        while slots[slot] >= 0 {
            let number = Int(slots[slot])
            if bytes(number).elementsEqual(key) {
                counts[number] += 1
                return Int32(number)
            }
            slot = (slot + 1) & mask
        }
        let number = Int32(counts.count)
        slots[slot] = number
        pool += key
        starts.append(UInt32(pool.count))
        counts.append(1)
        if counts.count * 2 > slots.count {
            grow()
        }
        return number
    }

    /// Double the slots and place every key again.
    private mutating func grow() {
        slots = [Int32](repeating: -1, count: slots.count * 2)
        let mask = slots.count - 1
        for number in 0..<counts.count {
            var slot = Int(truncatingIfNeeded: Self.hash(bytes(number))) & mask
            while slots[slot] >= 0 {
                slot = (slot + 1) & mask
            }
            slots[slot] = Int32(number)
        }
    }
}
