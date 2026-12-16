// The port of pinyinjs's src/decode/sandhi.ts. `SandhiOptions` is declared in
// ConvertOptions.swift.

/// Lower a third tone to a second where the syllable after it is a third too.
///
/// Reads the array as it stands, which is what makes the passes cyclic.
private func chain(_ applied: inout [Syllable], _ at: Int) {
    let syllable = applied[js: at]
    if syllable?.tone == .third && applied[js: at + 1]?.tone == .third {
        var lowered = syllable!
        lowered.tone = .second
        applied[at] = lowered
    }
}

/// Write third tones as seconds, over the domains the grouping describes.
///
/// Three passes, innermost first, each reading what the one before left:
/// within a constituent, between the constituents of a word (展覽 + 館 gives
/// `zhánlánguǎn`, 紙 + 老虎 gives `zhǐláohǔ`), and between a single-syllable
/// word and the word after it (很喜歡, 我也很好).
private func applyThirdTone(
    _ syllables: [Syllable], _ grouping: SandhiGrouping? = nil
) -> [Syllable] {
    var applied = syllables
    let junctions = junctionsOf(syllables.count, grouping)

    for pass in [junctions.inner, junctions.parts, junctions.words] {
        for at in pass {
            chain(&applied, at)
        }
    }

    return applied
}

/// Apply the tone sandhi that standard orthography writes.
///
/// The dictionary stores underlying tones; this puts the contextual ones back
/// over the whole syllable array, across word boundaries.
///
/// `characters` holds one 汉字 per syllable and tells 一 and 不 apart from the
/// syllables that sound like them; without it the pass falls back to the
/// spellings. `grouping` says where the words and their parts are; without it
/// the whole array is taken for a single word.
func applySandhi(
    _ syllables: [Syllable],
    _ options: SandhiOptions = SandhiOptions(yiBu: true),
    _ grouping: SandhiGrouping? = nil,
    _ characters: [String?]? = nil
) -> [Syllable] {
    let yiBu = options.yiBu
    let thirdTone = options.thirdTone
    var applied = thirdTone ? applyThirdTone(syllables, grouping) : syllables

    let endings = endingsOf(syllables.count, grouping)
    // An array iterator reads each element as it reaches it, so the loop
    // indexes the array as it stands rather than a copy.
    var at = 0
    while at < applied.count {
        defer { at += 1 }
        let syllable = applied[at]
        let character: String? = characters.flatMap { $0[js: at] ?? nil }
        let following = applied[js: at + 1]

        if yiBu && isYi(syllable, character) && syllable.tone == .first {
            // A 一 that is not counting keeps its citation tone.
            let isNamed = characters != nil && isNamingNumber(characters!, at)
            if !isNamed && isCounting(applied, at, characters ?? []) {
                // A 一 closing a longer word counts nothing: 唯一 is `wéiyī`
                // whatever comes next.
                let counted = endings.contains(at) ? nil : following
                var changed = syllable
                changed.tone = yiToneBefore(counted?.tone)
                applied[at] = changed
            }
            continue
        }
        // 不 flattens to second tone before a fourth, and keeps assimilating
        // at the end of a word: 决不会 is `juébú huì`.
        if yiBu
            && isBu(syllable, character)
            && syllable.tone == .fourth
            && following?.tone == .fourth
        {
            var changed = syllable
            changed.tone = .second
            applied[at] = changed
        }
    }

    return applied
}
