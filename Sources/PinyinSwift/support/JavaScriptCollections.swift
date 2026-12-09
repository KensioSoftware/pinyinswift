// Collection operations that behave as their JavaScript counterparts do.
//
// pinyinjs reads past the ends of arrays and gets `undefined`, slices with
// clamped and negative bounds, sorts stably, and iterates a `Map` in insertion
// order. Swift traps on the first two, does not promise the third, and has no
// ordered dictionary for the fourth. The port goes through these helpers
// wherever the difference could change a result.

extension Array {
    /// The element at an index, or `nil` outside the array, as `array[index]`
    /// reads in JavaScript.
    subscript(js index: Int) -> Element? {
        index >= 0 && index < count ? self[index] : nil
    }

    /// `at(index)`: a negative index counts back from the end.
    func jsAt(_ index: Int) -> Element? {
        self[js: index < 0 ? count + index : index]
    }

    /// `slice(start, end)`, with JavaScript's clamping and negative bounds.
    func jsSlice(_ start: Int, _ end: Int? = nil) -> [Element] {
        let from = jsSliceBound(start, count)
        let to = Swift.max(from, jsSliceBound(end ?? count, count))
        return Array(self[from..<to])
    }

    /// `toSorted` or `sort`: a stable sort, which JavaScript guarantees and
    /// Swift's `sorted(by:)` does not.
    func stableSorted(
        by areInIncreasingOrder: (Element, Element) throws -> Bool
    ) rethrows -> [Element] {
        try enumerated()
            .sorted { left, right in
                if try areInIncreasingOrder(left.element, right.element) {
                    return true
                }
                if try areInIncreasingOrder(right.element, left.element) {
                    return false
                }
                return left.offset < right.offset
            }
            .map(\.element)
    }
}

/// A slice bound clamped the way `Array.prototype.slice` clamps one.
func jsSliceBound(_ bound: Int, _ count: Int) -> Int {
    bound < 0 ? Swift.max(count + bound, 0) : Swift.min(bound, count)
}

/// A dictionary that remembers the order its keys were first set in, as a
/// JavaScript `Map` does.
///
/// Setting a key that is already present replaces its value and keeps its
/// place.
struct OrderedMap<Key: Hashable, Value> {
    private(set) var keys: [Key] = []
    private var values: [Key: Value] = [:]

    init() {}

    init(_ pairs: [(Key, Value)]) {
        for (key, value) in pairs {
            self[key] = value
        }
    }

    var count: Int {
        keys.count
    }

    var isEmpty: Bool {
        keys.isEmpty
    }

    subscript(key: Key) -> Value? {
        get { values[key] }
        set {
            if let newValue {
                if values.updateValue(newValue, forKey: key) == nil {
                    keys.append(key)
                }
            } else if values.removeValue(forKey: key) != nil {
                keys.removeAll { $0 == key }
            }
        }
    }

    func has(_ key: Key) -> Bool {
        values[key] != nil
    }

    /// The entries in insertion order.
    var entries: [(key: Key, value: Value)] {
        keys.map { ($0, values[$0]!) }
    }

    /// The values in insertion order.
    var orderedValues: [Value] {
        keys.map { values[$0]! }
    }
}

extension OrderedMap: Sendable where Key: Sendable, Value: Sendable {}
