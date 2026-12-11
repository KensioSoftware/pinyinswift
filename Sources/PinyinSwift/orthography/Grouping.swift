// The port of pinyinjs's src/orthography/grouping.ts.
//
// pinyinjs re-exports ADDRESS_PREFIX, COUNTED_UNIT, NAME_PARTS,
// SPACED_WORD_LIST, PLACE_GENERICS, LONE_NAME, LISTED_NAME and NUMBER_WORDS
// from here; in Swift they are module-wide already.

/// jieba's tags for the aspect particles 了, 着 and 过.
private let aspectTags: Set<String> = ["ul", "uz", "ug"]

/// Whether a word is one an aspect particle can attach to.
///
/// jieba's verb tags all begin `v`; an adjective takes one too, as 好了 does.
/// Anything else in front of a 了 is a sentence-final 了: 我还给你了 is
/// `Wǒ huán gěi nǐ le`.
private func isAspectHost(_ word: DecodedWord) -> Bool {
    word.partOfSpeech.jsHasPrefix("v") || word.partOfSpeech == "a"
}

/// jieba's tag for 着, and the catch-all tag it gives thousands of characters.
///
/// A `zg` word takes 着 alone: 穿着 is `chuānzhe`.
private let durativeTag = "uz"
private let catchAllTag = "zg"

/// The durative particle in both scripts.
private let durativeText: Set<String> = ["着", "著"]

/// Whether a word is the durative particle.
///
/// jieba tags 着 `uz` and the 繁體 著 `n`. A 著 the decode read neutral `zhe` is
/// the particle whatever its tag.
private func isDurative(_ word: DecodedWord) -> Bool {
    if word.partOfSpeech == durativeTag {
        return true
    }
    let syllable = word.reading[js: 0]
    let rest = word.reading.jsSlice(1)
    return durativeText.contains(word.text)
        && rest.isEmpty
        && syllable?.initial == .zh
        && syllable?.final == .e
        && syllable?.tone == .neutral
}

/// Whether a particle attaches to the word in front of it.
private func attachesTo(_ word: DecodedWord, _ head: DecodedWord) -> Bool {
    if isDurative(word) {
        return isAspectHost(head) || head.partOfSpeech == catchAllTag
    }
    return aspectTags.contains(word.partOfSpeech) && isAspectHost(head)
}

/// jieba's tag for a suffix, which is what 们 and 者 are.
private let suffixTag = "k"

/// 了, 着 and 过 attach to the verb in front of them.
///
/// GB/T 16159: 他看了 is `tā kànle`. It only joins what the decode had already
/// separated, and the readings do not change.
let aspectParticles = GroupingRule(
    name: "aspect-particles",
    apply: { words, _, _ in joinBackwards(words, attachesTo) }
)

/// A suffix attaches to the word in front of it: 我们 is `wǒmen`, 作者 is
/// `zuòzhě`.
let suffixes = GroupingRule(
    name: "suffixes",
    apply: { words, _, _ in
        joinBackwards(words) { word, _ in word.partOfSpeech == suffixTag }
    }
)

/// The rules applied by default, in order.
///
/// The hyphens come last, because every rule before them moves word boundaries
/// and a hyphen is a statement about where a boundary ended up.
let groupingRules: [GroupingRule] = [
    aspectParticles,
    suffixes,
    numberWords,
    placeGenerics,
    nameParts,
    spacedWordList,
    titledName,
    loneName,
    listedName,
    addressPrefix,
    countedUnit,
    aabbReduplication,
    ababReduplication,
    idiomHyphens,
]

/// Run the 分词连写 rules over a decoded run.
func applyGrouping(
    _ words: [DecodedWord],
    _ dictionary: PinyinDictionary,
    _ rules: [GroupingRule] = groupingRules,
    _ context: GroupingContext? = nil
) -> [DecodedWord] {
    var grouped = words
    for rule in rules {
        grouped = rule.apply(grouped, dictionary, context)
    }
    return grouped
}
