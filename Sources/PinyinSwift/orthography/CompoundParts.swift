// The port of pinyinjs's src/orthography/compound-parts.ts: the words inside a
// long dictionary entry.
//
// GB/T 16159-2012 5.3 writes a name of four syllables or more by its words:
// 无缝钢管 is `wúfèng gāngguǎn` and 环境保护规划 `huánjìng bǎohù guīhuà`. One
// that does not divide into words stays whole, as 研究生院 and 古生物学家 do.
// The dictionary holds many of these as one entry, and the decode returns the
// entry.

/// jieba's tags for a common noun and for a noun it calls a name of some other
/// kind, which holds the technical terms (无缝钢管, 集成电路).
///
/// Of the full tier's 13,380 four-character words tagged `n`, 7,317 halve into
/// two dictionary words with no three-character word across the middle, and
/// the frequent ones are compounds: 有限公司, 社会主义, 高速公路, 工作人员.
private let nounTags: Set<String> = ["n", "nz"]

/// The tags of the longer entries that divide: nouns, set phrases and entries
/// no source tags.
private let longTags: Set<String> = ["n", "l", ""]

/// Tails that are a suffix on the whole word and no word of their own.
///
/// 古生物学家 is 古生物学 and 家, and 学家 is in the dictionary only as the
/// end of such words.
private let suffixTails: Set<String> = ["学家", "學家"]

/// Whether characters make a word the dictionary holds.
private func isWord(_ dictionary: PinyinDictionary, _ characters: [String]) -> Bool {
    dictionary.lookup(characters.joined()) != nil
}

/// Whether characters make a word met on its own.
///
/// 急景流年 is tagged a noun and is a 成语, and 急景 is in the dictionary with
/// no count of its own.
private func isFreeWord(_ dictionary: PinyinDictionary, _ characters: [String]) -> Bool {
    (dictionary.frequencyOf(characters.joined()) ?? 0) > 0
}

/// Where a four-character word halves, or nil.
///
/// Both halves have to be words met on their own, and no three characters of
/// it may be a word. 糖尿病人 holds 糖尿病 and 研究生院 holds 研究生, so
/// neither is two disyllables.
private func halfOf(_ dictionary: PinyinDictionary, _ characters: [String]) -> Int? {
    // 世世代代 and 方方面面 are reduplications, written solid (5.4).
    if characters[js: 0] == characters[js: 1] && characters[js: 2] == characters[js: 3] {
        return nil
    }
    return isFreeWord(dictionary, characters.jsSlice(0, 2))
        && isFreeWord(dictionary, characters.jsSlice(2))
        && !isWord(dictionary, characters.jsSlice(0, 3))
        && !isWord(dictionary, characters.jsSlice(1))
        ? 2
        : nil
}

/// Where a longer entry divides into two words of two characters or more.
///
/// The cut with the commoner rarer half wins, so 国民生产总值 is 国民 and
/// 生产总值 and not 国民生产 and 总值.
private func cutOf(_ dictionary: PinyinDictionary, _ characters: [String]) -> Int? {
    var best: (at: Int, frequency: Int)?
    var at = 2
    while at <= characters.count - 2 {
        defer { at += 1 }
        let tail = characters.jsSlice(at).joined()
        guard let head = dictionary.frequencyOf(characters.jsSlice(0, at).joined()),
            let tailFrequency = dictionary.frequencyOf(tail),
            !suffixTails.contains(tail)
        else {
            continue
        }
        let frequency = min(head, tailFrequency)
        if best == nil || frequency > best!.frequency {
            best = (at, frequency)
        }
    }
    return best?.at
}

/// The character offsets a word divides at, in order.
func compoundCutsOf(_ dictionary: PinyinDictionary, _ characters: [String], _ tag: String) -> [Int]
{
    if characters.count < 4 {
        return []
    }
    if characters.count == 4 {
        let half = nounTags.contains(tag) ? halfOf(dictionary, characters) : nil
        return half.map { [$0] } ?? []
    }
    guard longTags.contains(tag), let at = cutOf(dictionary, characters) else {
        return []
    }
    func inner(_ part: [String]) -> [Int] {
        compoundCutsOf(dictionary, part, dictionary.lookup(part.joined())?.partOfSpeech ?? "")
    }
    return inner(characters.jsSlice(0, at)) + [at]
        + inner(characters.jsSlice(at)).map { at + $0 }
}

/// 无缝钢管 is `wúfèng gāngguǎn`: a long name is written by its words.
///
/// A four-character noun divides into two words where both halves are words.
/// A longer noun, set phrase or untagged entry divides in two where both parts
/// are words of two characters or more, and each part divides again by the
/// same test. A proper noun is left to `namePartsRule`, and a 成语 to the
/// hyphen list.
let compoundParts = GroupingRule(
    name: "compound-parts",
    apply: { words, dictionary, _ in
        words.flatMap { word -> [DecodedWord] in
            // 洋洋大观 is tagged a noun and both halves are words. The idiom
            // list writes its hyphen, and a space here would pre-empt it.
            if word.isProperNoun || !word.isKnown || hyphenatedIdiomForms.contains(word.text) {
                return [word]
            }
            let cuts = compoundCutsOf(dictionary, toCharacters(word.text), word.partOfSpeech)
            return cuts.isEmpty ? [word] : divideAt(word, cuts)
        }
    }
)
