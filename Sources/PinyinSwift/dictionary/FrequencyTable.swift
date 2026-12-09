// The reading half of pinyinjs's src/dictionary/frequency-table.ts.

/// How many frequency buckets there are.
let frequencyBuckets = 16

private let maxBucket = frequencyBuckets - 1

/// What choosing one more word costs the decoder, in buckets.
let wordCharge = 4.62

/// The decoding cost of a word in a bucket, where lower means more likely.
func costOfBucket(_ bucket: Int) -> Double {
    Double(maxBucket - bucket) + wordCharge
}

/// Quantised frequencies, packed two four-bit buckets per byte.
struct FrequencyTable: Sendable {
    private let packed: [UInt8]
    let size: Int

    init(packed: [UInt8], size: Int) {
        self.packed = packed
        self.size = size
    }

    /// The bucket at a position, 0 rarest to 15 commonest.
    func bucketOf(_ index: Int) -> Int {
        guard index >= 0, index < size else {
            return 0
        }
        let byte = Int(packed[js: index >> 1] ?? 0)
        return index % 2 == 0 ? byte >> 4 : byte & 0xF
    }

    func costOf(_ index: Int) -> Double {
        costOfBucket(bucketOf(index))
    }
}
