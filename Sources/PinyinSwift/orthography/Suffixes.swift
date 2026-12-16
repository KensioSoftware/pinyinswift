// The port of pinyinjs's src/orthography/suffixes.ts.

/// jieba's tag for a suffix, which is what 们 and 者 are.
private let suffixTag = "k"

/// A suffix attaches to the word in front of it.
///
/// 我们 is `wǒmen`, 作者 is `zuòzhě`. Same reasoning as the aspect particles: a
/// suffix that reached the decode as a word of its own was not in the
/// dictionary attached to anything.
let suffixes = GroupingRule(
    name: "suffixes",
    apply: { words, dictionary, _ in
        joinBackwards(words) { word, head in
            word.partOfSpeech == suffixTag
                || isQualitySuffix(word, head)
                || isErhuaOf(word, head, dictionary)
                || isSubstanceSuffix(word, head)
                || isSpeechOf(word, head)
        }
    }
)

/// Whether a word is 性 making a quality of the word before it.
///
/// 科学性 is `kēxuéxìng` (5.5). The word before has to be a noun, verb or
/// adjective of two characters or more, which leaves 性 alone where it is sex
/// or nature after a particle or a lone character.
private func isQualitySuffix(_ word: DecodedWord, _ head: DecodedWord) -> Bool {
    word.text == "性"
        && !head.isProperNoun
        && head.reading.count >= 2
        && startsWithAny(head.partOfSpeech, "nva")
}

/// The 儿 of 儿化, in both scripts.
private let erhuaEndings: Set<String> = ["儿", "兒"]
private let aLittleDian: Set<String> = ["点", "點"]

/// Whether a word is the 儿化 end of a word the dictionary holds without 儿.
///
/// 脚印儿 is `jiǎoyìnr` (6.1.9). The dictionary holds 脚印 and 印儿 and no
/// 脚印儿, so the decode reads 脚 and 印儿. The two are one word where the
/// characters without the 儿 make a tagged word. 点儿 is left out: it is *a
/// little* after any verb, and 要点儿 is no 要点.
private func isErhuaOf(
    _ word: DecodedWord, _ head: DecodedWord, _ dictionary: PinyinDictionary
) -> Bool {
    let characters = toCharacters(word.text)
    let stem = characters.jsSlice(0, -1)
    return !stem.isEmpty
        && erhuaEndings.contains(characters.jsAt(-1) ?? "")
        && !aLittleDian.contains(stem.joined())
        && word.reading.count == stem.count
        && word.separator == nil
        && !head.isProperNoun
        && (dictionary.lookup(head.text + stem.joined())?.partOfSpeech ?? "") != ""
}

/// Whether a word is 素 naming the substance of the noun before it.
///
/// 鱼腥草素 is `yúxīngcǎosù` (5.3). After a verb 素 is plain food (吃素), so
/// the word before has to be a noun of two characters or more.
private func isSubstanceSuffix(_ word: DecodedWord, _ head: DecodedWord) -> Bool {
    word.text == "素"
        && !head.isProperNoun
        && head.reading.count >= 2
        && head.partOfSpeech == "n"
}

/// Whether a word is 话 naming the speech of the place before it.
///
/// 广东话 is `Guǎngdōnghuà` and 上海话 `Shànghǎihuà` (6.3.3): one proper noun.
private func isSpeechOf(_ word: DecodedWord, _ head: DecodedWord) -> Bool {
    (word.text == "话" || word.text == "話")
        && head.isProperNoun
        && head.partOfSpeech == "ns"
        && head.reading.count >= 2
}

/// Whether a tag starts with one of a set of ASCII letters, as a
/// `/^[…]/u` test reads it.
func startsWithAny(_ tag: String, _ letters: String) -> Bool {
    guard let first = tag.unicodeScalars.first else {
        return false
    }
    return letters.unicodeScalars.contains(first)
}
