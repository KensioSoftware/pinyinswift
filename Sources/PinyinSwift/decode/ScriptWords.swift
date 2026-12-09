// The port of pinyinjs's src/decode/script-words.ts.

/// The script and region a target names.
func targetOf(_ target: ScriptTarget) -> (script: Script, region: Region) {
    if target == .zhHans {
        return (.hans, defaultRegion)
    }
    return (.hant, target == .zhHantHK ? .hk : defaultRegion)
}

/// Convert one word, preferring what a source wrote to what its characters
/// imply.
func convertWord(
    _ table: CharacterTable,
    _ words: WordTable,
    _ word: String,
    _ reading: [Syllable]
) -> [ScriptChoice] {
    let characters = toCharacters(word)
    // A word counts as attested only when it lines up character for
    // character.
    let attestedCharacters = words[word].map(toCharacters)
    let isAttested = attestedCharacters?.count == characters.count

    // A reading that covers a different number of characters than the word
    // has cannot be lined up with them: 儿化 writes two characters as one
    // syllable.
    let isAligned = reading.count == characters.count

    return characters.enumerated().map { at, character in
        let syllable = isAligned ? reading[js: at] : nil
        let conversion = table[character]
        let atReading = conversion?.form(atReading: conversionKey(syllable))
        let to =
            isAttested
            ? (attestedCharacters![js: at] ?? character)
            : table.convertCharacter(character, syllable)
        // Every form the table names but the one taken, the character's own
        // form among them.
        let alternatives = formsOf(conversion).filter { !$0.isIdentical(to: to) }
        return ScriptChoice(
            from: character,
            to: to,
            evidence: evidenceFor(isAttested, atReading != nil, !alternatives.isEmpty),
            alternatives: alternatives
        )
    }
}

/// Keep a word as it stands, for text already in the target script. Every
/// character is locked.
func keepWord(_ word: String) -> [ScriptChoice] {
    toCharacters(word).map { character in
        ScriptChoice(from: character, to: character, evidence: .locked, alternatives: [])
    }
}

/// Rank what settled a character, strongest evidence first.
///
/// `locked` depends on whether a rival form survived. 钟 has one 繁體 form by
/// the characters and 一见钟情 is 一見鍾情, which a word settles.
func evidenceFor(_ isAttested: Bool, _ isAtReading: Bool, _ hasRival: Bool) -> ScriptEvidence {
    if !hasRival {
        return .locked
    }
    if isAttested {
        return .word
    }
    return isAtReading ? .reading : .default
}
