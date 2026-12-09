// The port of pinyinjs's src/syllable/inventory.ts and separation.ts.

/// Whether a syllable is written in a tone it carries.
///
/// A syllable with no tone passes, and so does a spelling outside the
/// inventory. This answers which tones a syllable takes, and leaves which
/// syllables exist to ``dictionarySyllables``.
public func isAttestedTone(_ syllable: Syllable) -> Bool {
    guard let tone = syllable.tone else {
        return true
    }
    var toneless = syllable
    toneless.erhua = false
    toneless.tone = nil
    guard let tones = syllableTones[writeSyllable(toneless)] else {
        return true
    }
    return tones.contains(tone)
}

/// Drop the candidates whose syllable is never written in the tone given.
///
/// Wade-Giles `lo²` is 羅 luó or 咯 ló, and ló is no syllable of Mandarin.
/// When no candidate is written in its tone, all of them come back, since the
/// text may have meant one of them and got the tone wrong.
public func narrowToAttested(_ candidates: [Syllable]) -> [Syllable] {
    let attested = candidates.filter(isAttestedTone)
    return attested.isEmpty ? candidates : attested
}

/// The vowels a syllable may begin with only after an apostrophe (隔音符号).
///
/// i, u and ü are written y and w at the start of a syllable, so they never
/// need one.
public let separableVowels: [String] = ["a", "o", "e"]

/// Whether a written syllable begins with a, o or e.
///
/// Reading pinyin, a syllable cannot start there without an apostrophe before
/// it. Writing pinyin, the apostrophe has to be put there. Tone marks are
/// stripped first, so `ān`, `an1` and `ǎo` all count.
public func isSeparableStart(_ spelling: String) -> Bool {
    let first = stripToneMarks(spelling).lowercased().utf16Slice(0, 1)
    return separableVowels.contains { $0.isIdentical(to: first) }
}
