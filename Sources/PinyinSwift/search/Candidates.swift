// The port of pinyinjs's src/search/candidates.ts.

/// A reading in the dictionary's tone-numbered spelling, as `yin2 hang2`.
private func encodeReading(_ syllables: [Syllable]) -> String {
    syllables.map { writeSyllable($0, notation: .numbers) }.joined(separator: " ")
}

extension ReverseIndex {
    /// The reading the dictionary reports for a word, in numbered spelling.
    ///
    /// Asked of the dictionary rather than derived again, so a key the
    /// dictionary folds to another word reads as that word does.
    private func readingOf(_ word: String) -> String {
        dictionary.lookup(word).map { encodeReading($0.reading) } ?? ""
    }

    /// Every key a typed query can stand for.
    ///
    /// The query as typed, and the query with the 儿化 r added. `wan` has to
    /// reach 玩儿 as well as 玩, and the r is kept in the key so that `wanr`
    /// can still reach only 玩儿. The r can be left off inside a word too, so
    /// `jinge` has to reach 今儿个 (`jinrge`). The query names no syllable
    /// boundaries, so the r is tried at each position. Most of those keys hold
    /// nothing, and a lookup that misses is one binary search. Only one r is
    /// restored inside a word.
    ///
    /// Whatever these keys bring in is made honest by the filter, which is what
    /// stops `e` answering with 儿 and `buan` answering with 不然.
    private func keysOf(_ key: String) -> [String] {
        // Kept once each, because an r beside an r is the same key either side
        // of it, and in the order they were made.
        var keys: [String] = []
        var seen = Set<ExactString>()
        func add(_ found: String) {
            if seen.insert(ExactString(found)).inserted {
                keys.append(found)
            }
        }
        add(key)
        add(key + erhuaSuffix)
        let length = key.utf16.count
        if length > 1 {
            for at in 1..<length {
                let inner = key.utf16Slice(0, at) + erhuaSuffix + key.utf16Slice(at)
                add(inner)
                add(inner + erhuaSuffix)
            }
        }
        return keys
    }

    /// The positions in every group the keys reach, likeliest first.
    private func rankedPositions(_ keys: [String]) -> [UInt32] {
        let found = keys.flatMap { Array(positions(for: $0)) }
        let dictionary = dictionary
        return found.stableSorted {
            dictionary.frequencyAt(Int($0)) > dictionary.frequencyAt(Int($1))
        }
    }

    /// The words a pinyin query could be spelling, likeliest first.
    ///
    /// ```swift
    /// index.candidates(for: "shi") // 是, 时, 事, 使, 市, ...
    /// index.candidates(for: "shi4") // narrowed by tone
    /// index.candidates(for: "shì") // the same, written the other way
    /// index.candidates(for: "yinhang") // 銀行, 银行, 引吭, 引航, 印航
    /// ```
    ///
    /// A query is a whole reading, not a prefix: `yinhang` finds 银行 and
    /// `yinha` finds nothing. It may leave out the tones, the ü, the spaces
    /// between syllables and the r of 儿化.
    ///
    /// Both scripts are dictionary keys, so 银行 and 銀行 both come back
    /// unless ``CandidateOptions/script`` says which to keep.
    public func candidates(
        for query: String, options: CandidateOptions = CandidateOptions()
    )
        -> [String]
    {
        let read = readQuery(query)
        // Every key tried is the query with letters added, so a query longer
        // than the longest key reaches nothing. Asked first, because the keys
        // tried grow with the query and a long paste would otherwise build
        // thousands of them.
        if read.key.isEmpty || read.key.utf16.count > longestKey || (options.limit ?? 1) <= 0 {
            return []
        }
        let written = Array(read.written.utf16)

        var writings: [String: [[UInt16]]] = [:]
        var found: [String] = []
        for position in rankedPositions(keysOf(read.key)) {
            let word = dictionary.wordAt(Int(position))
            // A key in other than the canonical glyphs is never what
            // `lookup` returns, so it would only repeat a word already here.
            if !toCanonicalGlyphs(word).isIdentical(to: word) {
                continue
            }
            if spells(written, readingOf(word), &writings) {
                found.append(word)
            }
        }

        return narrowCandidates(found, options)
    }

    /// The other words read exactly as this one is, tones included,
    /// likeliest first.
    ///
    /// ```swift
    /// index.homophones(of: "长城") // 長城, 長程, 长程, 常程
    /// ```
    ///
    /// The word itself is never in its own list, nor its other-script writing
    /// when ``CandidateOptions/script`` is given. A word the dictionary does
    /// not hold has no homophones.
    public func homophones(
        of word: String, options: CandidateOptions = CandidateOptions()
    )
        -> [String]
    {
        guard let entry = dictionary.lookup(word) else {
            return []
        }
        let reading = encodeReading(entry.reading)
        var same: Set<ExactString> = [ExactString(word), ExactString(entry.word)]
        if let script = options.script {
            same.insert(ExactString(script.tables.toSimplified.convertCharacters(word)))
        }

        var found: [String] = []
        for position in rankedPositions([readingKey(reading)]) {
            let candidate = dictionary.wordAt(Int(position))
            if !toCanonicalGlyphs(candidate).isIdentical(to: candidate) {
                continue
            }
            let pairing =
                options.script.map { $0.tables.toSimplified.convertCharacters(candidate) }
                ?? candidate
            if same.contains(ExactString(candidate)) || same.contains(ExactString(pairing)) {
                continue
            }
            if readingOf(candidate).isIdentical(to: reading) {
                found.append(candidate)
            }
        }

        return narrowCandidates(found, options)
    }
}
