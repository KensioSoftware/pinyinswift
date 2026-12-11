// The port of pinyinjs's src/search/reverse-index.ts.

/// Which readings each word in a dictionary can be reached by.
///
/// The dictionary runs hanzi to reading. This index runs the other way, and
/// is derived from a loaded dictionary rather than read from a file. The
/// reading keys are one sorted blob searched by binary search, and each key's
/// postings are dictionary positions, sorted likeliest first during the build.
///
/// Building takes a moment on the `full` tier, so build it once, off the main
/// thread, and share the instance: it is immutable and `Sendable`. Use
/// ``ReverseIndexBuild`` to build it in slices.
///
/// ```swift
/// let index = ReverseIndex(dictionary)
/// index.candidates(for: "yinhang") // ["銀行", "银行", ...]
/// ```
public final class ReverseIndex: Sendable {
    /// The dictionary the index was derived from, which its postings are
    /// positions in.
    public let dictionary: PinyinDictionary

    private let keys: KeyIndex
    private let postings: [UInt32]
    private let starts: [UInt32]

    /// The length of the longest key, in UTF-16 code units, or 0 for an empty
    /// index.
    ///
    /// A query longer than this cannot be any key, and
    /// ``candidates(for:options:)`` checks it before it builds any.
    public let longestKey: Int

    /// Derive the whole index in one go.
    public convenience init(_ dictionary: PinyinDictionary) {
        var build = ReverseIndexBuild(dictionary)
        while true {
            if let built = build.step(positions: .max) {
                self.init(
                    dictionary, keys: built.keys, postings: built.postings, starts: built.starts)
                return
            }
        }
    }

    /// Wrap already-grouped postings.
    init(_ dictionary: PinyinDictionary, keys: KeyIndex, postings: [UInt32], starts: [UInt32]) {
        self.dictionary = dictionary
        self.keys = keys
        self.postings = postings
        self.starts = starts
        longestKey = keys.longestKeyLength
    }

    /// How many distinct readings the index holds.
    public var size: Int {
        keys.size
    }

    /// The dictionary positions read as a key, likeliest first.
    ///
    /// The key is the folded spelling ``readingKey(_:)`` produces: toneless,
    /// with no spaces, and ü written u. ``candidates(for:options:)`` turns
    /// what somebody types into one of these. Resolve a position with
    /// ``PinyinDictionary/wordAt(_:)``.
    public func positions(for key: String) -> ArraySlice<UInt32> {
        let found = keys.lookup(key)
        guard found.isKey else {
            return []
        }
        return postings[Int(starts[found.index])..<Int(starts[found.index + 1])]
    }
}
