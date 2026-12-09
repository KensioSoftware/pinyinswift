// The port of pinyinjs's src/transcription/spelling-index.ts.

/// Every syllable of the inventory, in the order pinyinjs's
/// `DICTIONARY_SYLLABLES` set iterates them.
///
/// ``dictionarySyllables`` is a Swift `Set`, which keeps no order. An index
/// built from it would list the candidates of an ambiguous spelling in another
/// order from pinyinjs's.
let orderedDictionarySyllables: [String] = uniqueExactly(attestedSyllables + rareSyllables)

/// An index from a written spelling to every syllable it stands for, which is
/// one for all but a handful.
///
/// Keys compare by Unicode scalar, as a JavaScript `Map`'s do.
typealias SpellingIndex = [ExactString: [Syllable]]

/// Index the whole inventory by how `spell` writes each of its syllables.
///
/// The syllables carry no tone. The tone is read off the marks separately.
func indexInventory(_ spell: (Syllable) -> String) -> SpellingIndex {
    var index: SpellingIndex = [:]
    for pinyin in orderedDictionarySyllables {
        guard let syllable = readSyllable(pinyin) else {
            continue
        }
        index[ExactString(spell(syllable)), default: []].append(syllable)
    }
    return index
}

/// Read a spelling out of an index, allowing for a 儿化 suffix on the end of
/// it.
///
/// Both readings can be real (Yale's `er` is 兒 ér, and 餓儿 with the suffix),
/// so both come back, less the ones Mandarin never writes in the tone given.
func readIndexed(
    _ index: SpellingIndex,
    _ spelling: String,
    _ tone: Tone?,
    _ suffix: String
) -> [Syllable] {
    func found(_ written: String, _ hasErhua: Bool) -> [Syllable] {
        (index[ExactString(written)] ?? []).map { syllable in
            var read = syllable
            read.tone = tone
            if hasErhua {
                read.erhua = true
            }
            return read
        }
    }

    let base =
        !spelling.isIdentical(to: suffix) && spelling.jsHasSuffix(suffix)
        ? spelling.utf16Slice(0, spelling.utf16.count - suffix.utf16.count)
        : ""
    return narrowToAttested(found(spelling, false) + (base.isEmpty ? [] : found(base, true)))
}
