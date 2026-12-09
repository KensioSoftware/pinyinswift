// The port of pinyinjs's src/decode/script-context.ts.

/// What a word in a run is converted against.
struct ScriptRunTables: Sendable {
    let dictionary: PinyinDictionary
    let table: CharacterTable
    let words: WordTable
}

/// Convert a word, then revisit its choices in the light of the run around
/// it: 与你无干 keeps 干 and 镜子里 writes 裡. `from` is where the word starts
/// in `characters`, which are the whole run's.
func convertInRun(
    _ tables: ScriptRunTables,
    _ word: String,
    _ reading: [Syllable],
    _ characters: [String],
    _ from: Int
) -> [ScriptChoice] {
    let converted = convertWord(tables.table, tables.words, word, reading)
    let kept = keepConcerning(converted, tables.dictionary, characters, from, reading)
    return writeInside(kept, tables.dictionary, characters, from)
}

/// Keep 干 where it means "to concern".
///
/// 干 read `gān` is 乾 when it means dry and stays 干 when it means to
/// concern, and the syllable cannot tell the two apart. The frames that read
/// it `gān` decide it here. See ``isConcerningAt(_:_:_:)``.
private func keepConcerning(
    _ choices: [ScriptChoice],
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ from: Int,
    _ reading: [Syllable]
) -> [ScriptChoice] {
    if reading.count != choices.count {
        return choices
    }
    return choices.enumerated().map { at, choice in
        guard choice.from.isIdentical(to: concerning),
            !choice.to.isIdentical(to: concerning),
            isGan(reading[js: at]),
            isConcerningAt(dictionary, characters, from + at)
        else {
            return choice
        }
        return ScriptChoice(
            from: choice.from,
            to: concerning,
            evidence: .reading,
            alternatives: ([choice.to] + choice.alternatives).filter {
                !$0.isIdentical(to: concerning)
            }
        )
    }
}
