// The port of pinyinjs's src/orthography/doubled-syllable.ts.

/// jieba's tags for the words that double: verbs, adjectives, nouns, numerals
/// and measure words, pinyinjs's `/^[vanmq]/u`. A doubled particle or pronoun
/// is a stutter or two clauses meeting.
private let doublingTagLetters = "vanmq"

/// Verbs that take another verb after them, where a repeat is two words.
///
/// 会会 and 要要 do not occur as reduplications, and 来来 and 去去 are halves
/// of 来来往往 and 来来去去. 九九 in 一九九八年 is two digits.
private let neverDoubled: Set<String> = Set(toCharacters("是有在会會要能来來去"))
    .union(quantityCharacters)

/// Whether two words are read the same way.
///
/// A caller's hint can read one 长 as `cháng` and the next as `zhǎng`, and
/// those are two words.
private func isSameReading(_ word: DecodedWord, _ previous: DecodedWord) -> Bool {
    let syllable = word.reading[js: 0]
    let before = previous.reading[js: 0]
    return syllable?.initial == before?.initial
        && syllable?.final == before?.final
        && syllable?.tone == before?.tone
}

/// Whether a word is a single syllable that doubles the one before it.
///
/// A name part is left out on either side. The 笑 after the name 王笑 is a
/// verb of its own.
private func isDoubled(_ word: DecodedWord, _ previous: DecodedWord) -> Bool {
    word.text.isIdentical(to: previous.text)
        && isSameReading(word, previous)
        && toCharacters(word.text).count == 1
        && word.reading.count == 1
        && previous.reading.count == 1
        && word.isKnown
        && !word.isProperNoun
        && !previous.isProperNoun
        && word.separator == nil
        && startsWithAny(word.partOfSpeech, doublingTagLetters)
        && !neverDoubled.contains(word.text)
}

/// 年年 is `niánnián` and 说说 `shuōshuo`: a doubled syllable is one word.
///
/// GB/T 16159-2012 5.4 writes 单音节词重叠 solid. Most are dictionary words
/// already (人人, 看看, 个个). The rest decode as the same character twice. A
/// doubled verb reads its second syllable in the neutral tone, as 看看
/// `kànkan` does, and the other classes keep both tones (`dàdà`,
/// `tiáotiáo`). A second syllable whose reading the caller asserted keeps its
/// tone.
///
/// A doubled two-syllable word is two words (`yánjiū yánjiū`), which is how
/// the decode leaves it.
let doubledSyllable = GroupingRule(
    name: "doubled-syllable",
    apply: { words, _, context in
        let hinted = context?.hinted ?? []
        var grouped: [DecodedWord] = []
        var offset = 0
        for word in words {
            let start = offset
            offset += characterCount(word.text)
            guard let head = grouped.last, isDoubled(word, head),
                grouped.jsAt(-2).map({ $0.text.isIdentical(to: word.text) }) != true
            else {
                grouped.append(word)
                continue
            }
            var repeated = word
            if word.partOfSpeech.jsHasPrefix("v") && !hinted.contains(start) {
                repeated.reading = word.reading.map { syllable in
                    var neutral = syllable
                    neutral.tone = .neutral
                    return neutral
                }
            }
            grouped[grouped.count - 1] = join(head, repeated)
        }
        return grouped
    }
)
