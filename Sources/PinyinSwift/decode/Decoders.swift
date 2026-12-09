// The port of pinyinjs's src/decode/decoders.ts.

/// A decoder: one run in, its words out.
typealias Decode =
    @Sendable (
        PinyinDictionary, String, DecodeContext, ResolvedHints?, ChineseLocale
    ) -> [ScoredWord]

/// The lattice decoder, without confidence.
let latticeDecoder: Decode = { dictionary, run, context, hints, locale in
    decodeRun(dictionary, run, readingRulesFor(locale), context.before, hints, context.after)
        .map { ScoredWord(word: $0, confidence: []) }
}

/// The lattice decoder, with confidence.
let scoredDecoder: Decode = { dictionary, run, context, hints, locale in
    decodeRunScored(dictionary, run, readingRulesFor(locale), context.before, hints, context.after)
}

/// The greedy baseline.
let greedyDecoder: Decode = { dictionary, run, _, _, _ in
    decodeGreedily(dictionary, run).map { ScoredWord(word: $0, confidence: []) }
}
