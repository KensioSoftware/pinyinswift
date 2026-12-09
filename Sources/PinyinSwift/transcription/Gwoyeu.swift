// The port of pinyinjs's src/transcription/gwoyeu.ts.
//
// Gwoyeu Romatzyh (國語羅馬字) spells the tone into the syllable: 山 shān is
// `shan`, 陝 shǎn is `shaan` and 善 shàn is `shann`. Writing is four mappings
// related by the tonal rules, and reading is an index keyed per tone.

/// Every syllable each spelling stands for, built four times over the
/// inventory so that each entry carries the tone its spelling means.
private let gwoyeuIndex: SpellingIndex = {
    var index: SpellingIndex = [:]
    for pinyin in orderedDictionarySyllables {
        guard let syllable = readSyllable(pinyin) else {
            continue
        }
        for tone in contourTones {
            var toned = syllable
            toned.tone = tone
            index[ExactString(toneForm(syllable, tone)), default: []].append(toned)
            var rhotacised = toned
            rhotacised.erhua = true
            index[ExactString(rhotacisedTone(rhotacised, tone)), default: []].append(rhotacised)
        }
    }
    return index
}()

/// Look a spelling up. The rhotacised forms are in the same index, since GR's
/// 儿化 is a fusion with nothing to take off the end.
private func lookUp(_ spelling: String) -> [Syllable] {
    gwoyeuIndex[ExactString(spelling)] ?? []
}

/// Read a Gwoyeu Romatzyh syllable: `jiow` becomes 就 jiù.
///
/// A leading dot is the neutral tone, and the tone the spelling behind it
/// carries becomes the ``Syllable/originalTone``. Returns every syllable the
/// spelling stands for, less those Mandarin never writes in the tone read, and
/// nothing for a spelling no syllable of the inventory writes.
public func readGwoyeu(_ text: String) -> [Syllable] {
    let written = text.jsTrimmed.nfc.lowercased()
    let isNeutral = written.jsHasPrefix(neutralMark)
    let found = lookUp(isNeutral ? written.utf16Slice(neutralMark.utf16.count) : written)
    return narrowToAttested(
        isNeutral
            ? found.map { syllable in
                var neutral = syllable
                neutral.tone = .neutral
                if let tone = syllable.tone {
                    neutral.originalTone = tone
                }
                return neutral
            }
            : found
    )
}
