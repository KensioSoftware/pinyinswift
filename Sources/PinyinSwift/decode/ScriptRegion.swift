// The port of pinyinjs's src/decode/script-region.ts.

/// Apply a region's 繁體 forms to a word's choices. A region rewrites forms
/// and never a reading.
func applyRegion(
    _ choices: [ScriptChoice],
    _ reading: [Syllable],
    _ region: Region,
    _ isAligned: Bool
) -> [ScriptChoice] {
    if region == defaultRegion {
        return choices
    }
    return choices.enumerated().map { at, choice in
        let syllable = isAligned ? reading[js: at] : nil
        // A regional form that needs the reading and has none is a guess,
        // whatever settled the script conversion: 著 is 着 or 著 in Hong Kong.
        let isGuess = isReadingSensitive(choice.to) && syllable == nil
        let to = toRegionalGlyph(choice.to, region, syllable)
        let alternatives = regionalAlternatives(choice, region, to, isGuess)
        return ScriptChoice(
            from: choice.from,
            to: to,
            // Hong Kong writes 台 for both 台 and 臺, so a region can leave
            // nothing to decide.
            evidence: evidenceAfter(choice, alternatives, isGuess),
            alternatives: alternatives
        )
    }
}

/// What settled a choice once the region has had its say.
private func evidenceAfter(
    _ choice: ScriptChoice, _ alternatives: [String], _ isGuess: Bool
) -> ScriptEvidence {
    if alternatives.isEmpty {
        return .locked
    }
    return isGuess ? .default : choice.evidence
}

/// The forms a choice was written against, in the region's own orthography,
/// plus the form a reading would have kept where the region made a guess.
private func regionalAlternatives(
    _ choice: ScriptChoice,
    _ region: Region,
    _ to: String,
    _ isGuess: Bool
) -> [String] {
    let forms =
        choice.alternatives.map { toRegionalGlyph($0, region) }
        + (isGuess ? regionalGlyphsOf(choice.to, region) : [])
    return uniqueExactly(forms).filter { !$0.isIdentical(to: to) }
}
