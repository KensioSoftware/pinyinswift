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

    /// The positions in every group a query can reach, likeliest first: the
    /// query's own, and the query with the 儿化 r on the end.
    private func rankedPositions(_ key: String) -> [UInt32] {
        let found = Array(positions(for: key)) + Array(positions(for: key + erhuaSuffix))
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
        if read.key.isEmpty {
            return []
        }
        let written = Array(read.written.utf16)

        var writings: [String: [[UInt16]]] = [:]
        var found: [String] = []
        for position in rankedPositions(read.key) {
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
        for position in rankedPositions(readingKey(reading)) {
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
