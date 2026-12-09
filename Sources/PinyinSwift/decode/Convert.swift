// The port of pinyinjs's src/decode/convert.ts.

extension PinyinDictionary {
    /// Convert hanzi to pinyin.
    ///
    /// Builds every candidate reading of each Han run, applies the reading
    /// rules, and decodes the cheapest reading. GB/T 16159 word grouping,
    /// tone sandhi, capitals and punctuation are then applied as the options
    /// ask. Text that is not Han passes through, with its numbers read.
    ///
    /// ```swift
    /// dictionary.convert("我们去银行") // "wǒmen qù yínháng"
    /// ```
    public func convert(_ text: String, options: ConvertOptions = ConvertOptions()) -> String {
        joinPieces(convertWith(latticeDecoder, self, text, options))
    }

    /// Convert hanzi to pinyin with the greedy baseline decoder.
    ///
    /// The decoder takes the longest dictionary word at each position. It is
    /// kept to measure ``convert(_:options:)`` against. Use that instead.
    public func convertGreedily(
        _ text: String, options: ConvertOptions = ConvertOptions()
    ) -> String {
        joinPieces(convertWith(greedyDecoder, self, text, options))
    }
}

/// Join a conversion's pieces back into the text they spell.
func joinPieces(_ pieces: [ConvertedPiece]) -> String {
    pieces.map(\.text).joined()
}
