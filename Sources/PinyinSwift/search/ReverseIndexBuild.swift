// The port of pinyinjs's src/search/reverse-index-build.ts and the stepper of
// reverse-index-passes.ts.

/// A reverse index being built a slice at a time.
///
/// Three passes over the dictionary (count the groups, fill them, rank them)
/// with a fourth between the first two that lays the groups out. Drive it with
/// ``step(positions:)`` until it returns the index, to spread the work out or
/// to report ``progress``. ``ReverseIndex/init(_:)`` builds in one go.
///
/// ```swift
/// var build = ReverseIndexBuild(dictionary)
/// var index = build.step()
/// while index == nil {
///     try Task.checkCancellation()
///     index = build.step()
/// }
/// ```
public struct ReverseIndexBuild: Sendable {
    private let dictionary: PinyinDictionary
    private let readings: DictionaryReadings
    private var state = ReverseIndexState()

    /// Start a build over a dictionary.
    public init(_ dictionary: PinyinDictionary) {
        self.dictionary = dictionary
        readings = dictionary.readingsInOrder()
    }

    /// How much of the build is done, from 0 to 1.
    public var progress: Double {
        progressOf(state.pass, state.at, readings.size, state.layout.groups)
    }

    /// Do some more of the work, and return the index once there is none
    /// left.
    ///
    /// `positions` bounds a step to that many dictionary positions, or that
    /// many reading groups during the last pass. The pass that sorts the
    /// reading keys cannot be divided, and is one step of its own. A finished
    /// build returns `nil`.
    ///
    /// The step and each pass stay out of line. Inlined into
    /// ``ReverseIndex/init(_:)``, they made one function large enough that
    /// the Xcode 26.6 optimiser ran for hours on it.
    @inline(never)
    public mutating func step(positions: Int = reverseIndexStep) -> ReverseIndex? {
        let readings = readings
        let dictionary = dictionary
        let keyAt = { (position: Int, key: inout [UInt8]) in
            readings.readingKeyAt(position, into: &key)
        }
        // Commonest first: the bucket, counted downwards.
        let rankOf = { (position: Int) in frequencyBuckets - 1 - dictionary.frequencyAt(position) }

        switch state.pass {
        case .counting:
            state.countPass(readings.size, keyAt, positions)
            return nil
        case .ordering:
            state.orderPass()
            return nil
        case .filling:
            state.fillPass(readings.size, positions)
            return nil
        case .ranking:
            guard state.rankPass(positions, rankOf) else {
                return nil
            }
            let layout = state.layout
            state.layout = .empty
            return ReverseIndex(
                dictionary,
                keys: KeyIndex(
                    units: layout.keys),
                postings: layout.postings,
                starts: layout.starts
            )
        case .done:
            return nil
        }
    }
}
