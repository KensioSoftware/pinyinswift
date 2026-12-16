// The port of pinyinjs's src/orthography/aspect-hosts.ts: the words an aspect
// particle attaches to.

/// Tags of words no aspect particle follows.
///
/// jieba gives a word one tag, and for many verbs it is the wrong one: 给 is
/// `p`, 问 and 整理 are `n`, 等 is `u`. The tag of the word in front says too
/// little to pick out the verbs, so a particle attaches to any word except
/// these. A pronoun, a time word, a conjunction, a particle or an interjection
/// is never a verb: 我还给你了 is `Wǒ huángěi nǐ le`.
///
/// 过 is tagged the experiential particle and is left out. A 过 that reaches
/// here as a word of its own is the verb: 过着幸福的生活 is `guòzhe xìngfú de
/// shēnghuó`.
private let bareTags: Set<String> = [
    "r", "t", "c", "y", "e", "o", "uj", "uv", "ul", "uz", "x", "eng",
]

/// 所, which a 著 `zhù` follows: 孙子所著的兵法.
private let nominaliser = "所"

/// Whether an aspect particle can attach to a word.
///
/// A name takes none (汤姆了 is a sentence-final 了) and a count takes none
/// (三天了, 二十岁了).
func isHost(_ word: DecodedWord) -> Bool {
    !word.isProperNoun
        && !bareTags.contains(word.partOfSpeech)
        && word.text != nominaliser
        && !startsCount(word)
}

/// Whether a word is tagged a verb or an adjective.
///
/// jieba's verb tags all begin `v`, and an adjective takes aspect too, as 好了
/// does.
func isTaggedVerbal(_ word: DecodedWord) -> Bool {
    word.partOfSpeech.jsHasPrefix("v") || word.partOfSpeech == "a"
}

/// jieba's tag for a preposition.
private let prepositionTag = "p"

/// Whether a word is one a 了 with nothing after it attaches to.
///
/// A run that ends on 了 with no punctuation after it gives no sign of where
/// its clause ends, and only a word tagged a verb takes the 了: 讨论并通过了 is
/// `tǎolùn bìng tōngguòle`, and 喝太多酒了 keeps `jiǔ le`. 通过 and 经过 are
/// tagged prepositions and are verbs as well.
func isTaggedHost(_ word: DecodedWord) -> Bool {
    isTaggedVerbal(word) || (word.partOfSpeech == prepositionTag && word.reading.count == 2)
}
