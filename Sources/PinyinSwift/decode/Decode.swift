// The port of pinyinjs's src/decode/decode.ts.

/// Decode a run of Han characters into words.
func decodeRun(
    _ dictionary: PinyinDictionary,
    _ run: String,
    _ rules: [EdgeRule] = readingRules,
    _ before: String = "",
    _ hints: ResolvedHints? = nil,
    _ after: String = ""
) -> [DecodedWord] {
    let held = runLattice(
        dictionary, run, rules, DecodeContext(before: before, after: after), hints)
    let units = decodeReadings(held.lattice, projectReadings(held.lattice))
    return runGroups(held, units).map { wordFrom(dictionary, held.lattice, $0) }
}

/// Decode a run of Han characters into words, with the confidence of each
/// syllable.
func decodeRunScored(
    _ dictionary: PinyinDictionary,
    _ run: String,
    _ rules: [EdgeRule] = readingRules,
    _ before: String = "",
    _ hints: ResolvedHints? = nil,
    _ after: String = ""
) -> [ScoredWord] {
    let held = runLattice(
        dictionary, run, rules, DecodeContext(before: before, after: after), hints)
    let units = scoreReadings(held.lattice, projectReadings(held.lattice))
    return runGroups(held, units).map { group in
        ScoredWord(
            word: wordFrom(dictionary, held.lattice, group),
            confidence: group.flatMap { unit in
                unit.reading.map { _ in
                    ReadingConfidence(isLocked: unit.isLocked, alternatives: unit.alternatives)
                }
            }
        )
    }
}
