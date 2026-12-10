// The port of pinyinjs's src/search/match.ts.

extension PinyinDictionary {
    /// Find where a pinyin query matches a Chinese text, for filtering and
    /// highlighting.
    ///
    /// ```swift
    /// dictionary.match("bjdx", in: "北京大学")?.ranges // [MatchRange(at: 0, length: 4)]
    /// ```
    ///
    /// The query is what somebody types on a Latin keyboard: full syllables
    /// joined or spaced (`beijing`, `bei jing`), initials (`bj`), the two
    /// mixed (`beij`, `bjing`), tones as digits (`bei3jing1`), and `v` or `u:`
    /// for ü. A tone written as a mark is ignored. Returns `nil` where the
    /// query matches nowhere.
    ///
    /// No index is needed. The query is tested as a path over each
    /// character's readings, so every reading of a polyphone matches: 行 is
    /// found by `xing` and by `hang`. The reading the decoder settles on in
    /// context then ranks them, so `yh` scores higher than `yx` over 银行.
    ///
    /// Ranges count Unicode scalars from the start of the text. The `core`
    /// tier has everything this needs.
    public func match(_ query: String, in haystack: String) -> PinyinMatch? {
        let normalised = normaliseQuery(query)
        if normalised.isEmpty || haystack.isEmpty {
            return nil
        }
        var search = MatchSearch(self, haystack, normalised)
        return search.best()
    }
}
