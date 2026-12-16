// The port of pinyinjs's src/decode/neutral-bu.ts.
//
// Where 不 loses its tone: inside a potential complement (睡不着 `shuì bu
// zháo`, 看不见 `kànbujiàn`) and in words that grew out of one (对不起, 差不多).
// The dictionary stores every 不 as `bù`, so this pass runs over the decoded
// words before sandhi. 國語 keeps the tone, so the pass is for 普通话 only.

/// Whether a 不 stands between a verb and its complement.
///
/// `result` is what follows the 不, which is the next word for a 不 standing
/// alone and the rest of the word for one the decode joined to it, such as
/// the 不到 of 做不到. `following` is the word after that.
private func isBetween(_ before: DecodedWord, _ result: String, _ following: DecodedWord?) -> Bool {
    let verb = toCharacters(before.text)
    let last = verb.jsAt(-1) ?? ""
    if last == toCharacters(result)[js: 0]
        || buAspect.contains(last)
        || last == shortOf
    {
        return false
    }
    let complement = withoutParticles(result)
    if complement == dao && startsCount(following) {
        return false
    }
    return before.partOfSpeech.jsHasPrefix("v")
        && crossComplements.contains(complement)
        && (!takesClause.contains(before.text) || afterClause.contains(complement))
}

/// Whether the 不 opening a word is the toneless one of a potential
/// complement.
///
/// A 不 standing alone takes its complement from the word after it, and one
/// the decode joined into a longer word from the rest of that word.
private func isComplementBu(
    _ word: DecodedWord,
    _ before: DecodedWord?,
    _ after: DecodedWord?,
    _ beyond: DecodedWord?,
    _ seesWords: Bool
) -> Bool {
    let characters = toCharacters(word.text)
    guard let before, characters[js: 0] == buCharacter else {
        return false
    }
    if characters.count > 1 {
        return isBetween(before, characters.jsSlice(1).joined(), after)
    }
    guard let after else {
        return false
    }
    // The 了 rule finds the verb by the characters, and can read `liǎo` after
    // a word that is no verb at all, as in 但现在不了.
    return (isReadResult(after) && before.partOfSpeech.jsHasPrefix("v"))
        || (seesWords && isBetween(before, after.text, beyond))
}

/// The readings of a run's words with the complement 不 that `scope` names
/// made toneless.
///
/// `readings` holds one reading per word, which may be a locale's rather than
/// the decoded one, and a word whose reading does not line up with its
/// characters is left alone.
func neutraliseBu(
    _ dictionary: PinyinDictionary,
    _ words: [DecodedWord],
    _ readings: [[Syllable]],
    _ locale: ChineseLocale,
    _ scope: TonelessBu = .all
) -> [[Syllable]] {
    if locale != .zhCN || scope == .never {
        return readings
    }
    let inWords = scope != .phrases
    let inPhrases = scope != .words
    let seesWords = holdsWords(dictionary)
    return readings.enumerated().map { index, reading in
        guard let word = words[js: index] else {
            return reading
        }
        if toCharacters(word.text).count != reading.count {
            return reading
        }
        if isWordComplement(word) {
            return inWords ? withToneless(reading, 1) : reading
        }
        return inPhrases
            && isComplementBu(
                word,
                words[js: index - 1],
                words[js: index + 1],
                words[js: index + 2],
                seesWords
            )
            ? withToneless(reading, 0)
            : reading
    }
}
