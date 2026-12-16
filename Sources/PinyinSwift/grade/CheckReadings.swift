// The port of pinyinjs's src/grade/check-readings.ts.

/// An expected syllable, with everything a typed one is allowed to be.
struct ExpectedSyllable: Sendable {
    let syllable: Syllable
    /// Which tones each acceptable toneless spelling may carry.
    let accepted: [ExactString: Set<Tone?>]
    /// Whether a word may begin here.
    let acceptsBreak: Bool
    /// Whether this may be written on to the syllable before it.
    let acceptsJoin: Bool
    let source: String?
    let at: Int
}

/// Read the text, and work out what each typed syllable is allowed to be.
func expectedReading(
    _ dictionary: PinyinDictionary,
    _ text: String,
    _ options: ConvertOptions
) -> [ExpectedSyllable] {
    let readings = readingsEachWay(dictionary, text, options)

    return readings.written.enumerated().map { index, written in
        // Sliced rather than indexed, so that a conversion reporting fewer
        // syllables than the others contributes nothing.
        let alternate = [readings.said, readings.toned].flatMap {
            $0.jsSlice(index, index + 1).map(\.syllable)
        }
        let other = readings.spaced.jsSlice(index, index + 1).map(\.junction)
        return ExpectedSyllable(
            syllable: written.syllable,
            accepted: acceptedReadings([written.syllable] + alternate + rejectedReadings(written)),
            // A hyphen is neither a break nor a join, and so allows both.
            acceptsBreak: written.junction != .join || other.contains { $0 != .join },
            acceptsJoin: written.junction != .boundary || other.contains { $0 != .boundary },
            source: written.piece.source,
            at: written.at
        )
    }
}
