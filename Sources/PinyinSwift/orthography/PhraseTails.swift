// The port of pinyinjs's src/orthography/phrase-tails.ts: set phrases the
// dictionary holds whole and the standard writes as words.
//
// jieba tags 干什么 and 没什么 `l`, a set phrase rather than a word, and the
// full tier carries phrases with no tag at all, 等一会儿 and 等一下 among
// them. The decode reads them as one word each, which keeps their readings
// right, and GB/T 16159 writes the pronoun 什么 and the verbal measures 一下
// and 一会儿 apart from the verb in front: `gàn shénme`, `děng yíhuìr`.

/// The tails written apart, in both scripts.
private let tails: [String] = ["什么", "什麼", "一会儿", "一會兒", "一会", "一會", "一下"]

/// jieba's tag for a set phrase. A phrase with no tag is one too.
private let phraseTags: Set<String> = ["l", ""]

/// The 儿 of 儿化, which shares a syllable with the character before it.
private let erhuaCharacters: Set<String> = ["儿", "兒"]

/// Cut a word's reading after its first characters, where 儿化 allows it.
///
/// A 儿 later in the word has no syllable of its own, so the head's syllables
/// are still one per character as long as no 儿 falls inside the head or
/// straight after it.
private func cutAfter(_ word: DecodedWord, _ characters: [String], _ at: Int) -> [DecodedWord]? {
    if characters.jsSlice(0, at + 1).contains(where: { erhuaCharacters.contains($0) }) {
        return nil
    }
    func part(_ text: String, _ from: Int, _ to: Int? = nil) -> DecodedWord {
        DecodedWord(
            text: text,
            reading: word.reading.jsSlice(from, to),
            isProperNoun: word.isProperNoun,
            partOfSpeech: word.partOfSpeech,
            isKnown: word.isKnown
        )
    }
    var head = part(characters.jsSlice(0, at).joined(), 0, at)
    if let separator = word.separator {
        head.separator = separator
    }
    return [head, part(characters.jsSlice(at).joined(), at)]
}

/// The parts a set phrase is written in, or the phrase whole.
private func phraseParts(_ word: DecodedWord, _ dictionary: PinyinDictionary) -> [DecodedWord] {
    if !phraseTags.contains(word.partOfSpeech) || !word.isKnown {
        return [word]
    }
    let tail = tails.first { ending in
        word.text.jsHasSuffix(ending) && !word.text.isIdentical(to: ending)
    }
    guard let tail else {
        return [word]
    }
    let characters = toCharacters(word.text)
    let at = characters.count - toCharacters(tail).count
    if dictionary.lookup(characters.jsSlice(0, at).joined()) == nil {
        return [word]
    }
    return cutAfter(word, characters, at) ?? [word]
}

/// 干什么 is `gàn shénme`, 等一会儿 `děng yíhuìr`.
///
/// Only phrases: 为什么 is tagged a pronoun and stays `wèishénme`, 一会儿 a
/// numeral and 不一会儿 one too. The part in front has to be a word the
/// dictionary holds, so a phrase is never cut through the middle of one.
let phraseTailsRule = GroupingRule(
    name: "phrase-tails",
    apply: { words, dictionary, _ in
        words.flatMap { phraseParts($0, dictionary) }
    }
)
