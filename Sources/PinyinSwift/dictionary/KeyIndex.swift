// The port of pinyinjs's src/dictionary/key-index.ts.

/// The result of searching a ``KeyIndex``.
struct KeyLookup: Sendable {
    /// Whether the needle is a key.
    let isKey: Bool
    /// Whether some key starts with the needle. An exact match counts.
    let isPrefix: Bool
    /// The first key at or after the needle in key order.
    let index: Int

    static let notFound = KeyLookup(isKey: false, isPrefix: false, index: 0)
}

/// A sorted list of keys held as one UTF-16 blob, searched by binary search.
///
/// The keys are ordered by UTF-16 code unit, which is how JavaScript compares
/// strings and how pinyinjs sorts them. That order differs from Unicode scalar
/// order for characters beyond the Basic Multilingual Plane, so the blob is
/// held and compared as UTF-16 code units.
struct KeyIndex: Sendable {
    /// Every key, newline-separated, as UTF-16 code units.
    private let units: [UInt16]
    /// Where each key starts, and one past the end of the last.
    private let offsets: [UInt32]

    private static let separator: UInt16 = 0x0A

    /// Index a newline-separated blob of keys that is already sorted.
    init(units: [UInt16]) {
        self.units = units
        guard !units.isEmpty else {
            offsets = [0]
            return
        }
        var starts: [UInt32] = [0]
        for (at, unit) in units.enumerated() where unit == Self.separator {
            starts.append(UInt32(at + 1))
        }
        starts.append(UInt32(units.count + 1))
        offsets = starts
    }

    /// Index a newline-separated blob of keys that is already sorted.
    init(_ keys: String) {
        self.init(units: Array(keys.utf16))
    }

    /// Index keys in any order.
    init(keys: [String]) {
        let sorted = keys.map { Array($0.utf16) }.sorted { $0.lexicographicallyPrecedes($1) }
        self.init(units: Array(sorted.joined(separator: [Self.separator])))
    }

    var size: Int {
        offsets.count - 1
    }

    /// The length of the longest key, in UTF-16 code units, or 0 for an empty
    /// index.
    var longestKeyLength: Int {
        zip(offsets, offsets.dropFirst()).reduce(0) { longest, bounds in
            max(longest, Int(bounds.1 - bounds.0) - 1)
        }
    }

    /// The key at a position, or the empty string outside the index.
    func keyAt(_ index: Int) -> String {
        guard index >= 0, index + 1 < offsets.count else {
            return ""
        }
        let start = Int(offsets[index])
        let end = Int(offsets[index + 1]) - 1
        return String(decoding: units[start..<end], as: UTF16.self)
    }

    /// Call `body` with each Unicode scalar value of the key at a position,
    /// without building a string, until it returns `false`. An unpaired
    /// surrogate is passed as its own value. Nothing is called outside the
    /// index.
    func forEachScalar(at index: Int, _ body: (UInt32) -> Bool) {
        guard index >= 0, index + 1 < offsets.count else {
            return
        }
        var at = Int(offsets[index])
        let end = Int(offsets[index + 1]) - 1
        while at < end {
            let unit = units[at]
            var value = UInt32(unit)
            if (0xD800..<0xDC00).contains(unit), at + 1 < end,
                (0xDC00..<0xE000).contains(units[at + 1])
            {
                value = 0x10000 + (UInt32(unit - 0xD800) << 10) + UInt32(units[at + 1] - 0xDC00)
                at += 1
            }
            at += 1
            if !body(value) {
                return
            }
        }
    }

    /// Search for a needle.
    func lookup(_ needle: String) -> KeyLookup {
        lookup(units: Array(needle.utf16))
    }

    /// Search for a needle given as UTF-16 code units.
    func lookup(units needle: [UInt16]) -> KeyLookup {
        if needle.isEmpty || size == 0 {
            return .notFound
        }
        return units.withUnsafeBufferPointer { blob in
            offsets.withUnsafeBufferPointer { offsets in
                needle.withUnsafeBufferPointer { needle in
                    var low = 0
                    var high = size - 1
                    var bound = size
                    while low <= high {
                        let middle = (low + high) >> 1
                        let start = Int(offsets[middle])
                        let end = Int(offsets[middle + 1]) - 1
                        if !Self.precedes(blob, start, end, needle) {
                            bound = middle
                            high = middle - 1
                        } else {
                            low = middle + 1
                        }
                    }
                    if bound >= size {
                        return .notFound
                    }
                    let start = Int(offsets[bound])
                    let end = Int(offsets[bound + 1]) - 1
                    // Matched against the blob directly: a needle longer than
                    // the key runs into the separator and fails, and needles
                    // never contain one.
                    var isPrefix = start + needle.count <= blob.count
                    if isPrefix {
                        for at in 0..<needle.count where blob[start + at] != needle[at] {
                            isPrefix = false
                            break
                        }
                    }
                    let isKey = isPrefix && end - start == needle.count
                    return KeyLookup(isKey: isKey, isPrefix: isPrefix, index: bound)
                }
            }
        }
    }

    /// Whether the key between two offsets sorts before the needle.
    private static func precedes(
        _ blob: UnsafeBufferPointer<UInt16>,
        _ start: Int,
        _ end: Int,
        _ needle: UnsafeBufferPointer<UInt16>
    ) -> Bool {
        let length = Swift.min(end - start, needle.count)
        for at in 0..<length {
            let left = blob[start + at]
            let right = needle[at]
            if left != right {
                return left < right
            }
        }
        return end - start < needle.count
    }

    func has(_ needle: String) -> Bool {
        lookup(needle).isKey
    }

    func hasPrefix(_ needle: String) -> Bool {
        lookup(needle).isPrefix
    }
}
