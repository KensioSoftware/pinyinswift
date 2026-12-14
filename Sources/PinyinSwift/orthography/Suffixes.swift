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
    apply: { words, _, _ in
        joinBackwards(words) { word, head in
            word.partOfSpeech == suffixTag
                || isQualitySuffix(word, head)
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
