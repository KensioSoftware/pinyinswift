// The port of pinyinjs's src/decode/neutral-localisers.ts.
//
// Where a 方位词 loses its tone. GB/T 16159-2012 prints 里 after a noun
// without a tone (河里 `hé li`, 商店里 `shāngdiàn li`) and the 面 of a
// two-syllable 方位词 the same way (上面 `shàngmian`, 外面 `wàimian`). The
// dictionary reads 里 `lǐ` wherever it stands alone, and its sources disagree
// about 面 from word to word.
//
// The standard is not consistent either: it prints 前面 `qiánmiàn` once, and
// 心里, one word, `xīnlǐ`. This pass follows the majority of its examples, and
// leaves a word such as 心里 or 家里 to the dictionary. 國語 keeps the tone,
// so the pass is for 普通话 only.

/// 里 standing as a word of its own, in each form it is written in.
private let inside: Set<String> = ["里", "裡", "裏"]

/// The tag prefix jieba gives a noun, a place name among them.
private let nounTag = "n"

/// The first halves of the 方位词 that end in 面.
///
/// 对面, 表面 and 方面 are nouns with a 面 that keeps its tone, and are not
/// listed.
private let sides = Set(toCharacters("上下前后後里裡裏外"))
private let face = "面"

/// Whether a word is 里 after a noun.
///
/// 三里路 counts in 里 and 往里走 walks inwards. Only a noun in front makes it
/// the *in* of 河里. A 里 written with a hyphen in front belongs to a word
/// another rule divided, and keeps its tone.
private func isInsideNoun(_ word: DecodedWord, _ before: DecodedWord?) -> Bool {
    inside.contains(word.text)
        && before?.partOfSpeech.jsHasPrefix(nounTag) == true
        && word.separator == nil
}

/// Whether a word is a 方位词 of two characters ending in 面.
private func isSide(_ word: DecodedWord) -> Bool {
    let characters = toCharacters(word.text)
    return characters.count == 2 && sides.contains(characters[0]) && characters[1] == face
}

/// The readings of a run's words with the tone taken off 里 after a noun and
/// off the 面 of a 方位词.
///
/// `readings` holds one reading per word, which may be a locale's, and a word
/// whose reading does not line up with its characters is left alone.
func neutraliseLocalisers(
    _ words: [DecodedWord],
    _ readings: [[Syllable]],
    _ locale: ChineseLocale,
    _ isToneless: Bool = true
) -> [[Syllable]] {
    if locale != .zhCN || !isToneless {
        return readings
    }
    return readings.enumerated().map { index, reading in
        guard let word = words[js: index] else {
            return reading
        }
        if toCharacters(word.text).count != reading.count {
            return reading
        }
        if isInsideNoun(word, words[js: index - 1]) {
            return withToneless(reading, 0)
        }
        return isSide(word) ? withToneless(reading, 1) : reading
    }
}
