// The port of pinyinjs's src/orthography/aspect-particles.ts: the aspect
// particles 了, 着 and 过, which attach to the verb in front.

/// jieba's tags for the aspect particles 了, 着 and 过.
private let aspectTags: Set<String> = ["ul", "uz", "ug"]

/// Whether a word is one an aspect particle can attach to.
///
/// jieba's verb tags all begin `v`; an adjective takes one too, as 好了 does.
/// Anything else in front of a 了 is a sentence-final 了 rather than an aspect
/// marker, and is written on its own: 我还给你了 is `Wǒ huángěi nǐ le`, not
/// `nǐle`.
private func isAspectHost(_ word: DecodedWord) -> Bool {
    word.partOfSpeech.jsHasPrefix("v") || word.partOfSpeech == "a"
}

/// jieba's tag for 着, and the catch-all tag it gives thousands of characters.
///
/// 穿 is tagged `zg`, and so are 很 and 块, which no aspect particle follows. A
/// `zg` word takes 着 alone: 穿着 is `chuānzhe`, the way 看着 is `kànzhe`.
private let durativeTag = "uz"
private let catchAllTag = "zg"

/// The durative particle in both scripts.
private let durativeText: Set<String> = ["着", "著"]

/// Whether a word is the durative particle.
///
/// jieba tags 着 `uz` and the 繁體 著 `n`, after 著 `zhù` *a written work*. A 著
/// the decode read neutral `zhe` is the particle whatever its tag.
private func isDurative(_ word: DecodedWord) -> Bool {
    if word.partOfSpeech == durativeTag {
        return true
    }
    let syllable = word.reading[js: 0]
    return durativeText.contains(word.text)
        && word.reading.count <= 1
        && syllable?.initial == .zh
        && syllable?.final == .e
        && syllable?.tone == .neutral
}

/// Whether a particle attaches to the word in front of it.
private func attachesTo(_ word: DecodedWord, _ head: DecodedWord) -> Bool {
    if isDurative(word) {
        return isAspectHost(head)
            || head.partOfSpeech == catchAllTag
            || experiencing.contains(head.text)
    }
    return aspectTags.contains(word.partOfSpeech)
        && (isAspectHost(head) || isVerbalPreposition(word, head))
}

/// 过 in both scripts, which jieba tags as the aspect particle. Before 着 it
/// is the verb: 过着幸福的生活 is `guòzhe xìngfú de shēnghuó`.
private let experiencing: Set<String> = ["过", "過"]

/// jieba's tag for a preposition, and the tag of 了.
private let prepositionTag = "p"
private let perfectiveTag = "ul"

/// Whether a 了 follows a two-character word jieba tags a preposition.
///
/// 通过 and 经过 are tagged `p` and are verbs as well. No 了 follows a
/// preposition, so the word before one is the verb: 讨论并通过了 is `tǎolùn
/// bìng tōngguòle`.
private func isVerbalPreposition(_ word: DecodedWord, _ head: DecodedWord) -> Bool {
    word.partOfSpeech == perfectiveTag
        && head.partOfSpeech == prepositionTag
        && head.reading.count == 2
}

/// Whether a word is a 了 `le` that could end a sentence.
///
/// GB/T 16159 6.1.4.4 attaches 了 to its verb, and its note writes apart a 了
/// at the end of a sentence, which is the modal particle as well: 我了解了 is
/// `Wǒ liǎojiě le`, and 他看了三本书 keeps `kànle`. Whether the 了 is the last
/// word before a sentence's closing mark is the caller's to say.
private func isSentenceFinalLe(_ word: DecodedWord) -> Bool {
    let syllable = word.reading[js: 0]
    return word.text == "了"
        && word.reading.count <= 1
        && syllable?.initial == .l
        && syllable?.final == .e
        && syllable?.tone == .neutral
}

/// 了, 着 and 过 attach to the verb in front of them, except a 了 that ends a
/// sentence: 他看了三本书 is `Tā kànle sān běn shū`, and 我了解了。 is `Wǒ
/// liǎojiě le.`
let aspectParticles = GroupingRule(
    name: "aspect-particles",
    apply: { words, _, context in
        guard let last = words.last, context?.endsSentence == true, isSentenceFinalLe(last) else {
            return joinBackwards(words, attachesTo)
        }
        return joinBackwards(words.jsSlice(0, -1), attachesTo) + [last]
    }
)
