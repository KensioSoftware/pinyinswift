// The port of pinyinjs's src/orthography/saying-parts.ts: the words inside a
// set phrase the dictionary holds as one entry.
//
// GB/T 16159-2012 6.1.12 writes a four-syllable 成语 as one word and every
// other 熟语 by its words: 八竿子打不着 is `bā gānzi dǎ bù zháo`. 6.1.7 writes
// 为人民服务 `wèi rénmín fúwù`. The dictionary holds thousands of these as
// entries, and the decode returns the entry.

/// The shortest entry read as a phrase. Four characters is a 成语 or a
/// compound, and CompoundParts.swift and the idiom list have those.
private let shortestPhrase = 5

/// The tags of the entries that divide: sayings jieba tags a set phrase or an
/// idiom, and entries no source tags.
///
/// Nouns are left out. A long noun that CompoundParts.swift leaves whole is
/// mostly a stem and its suffix (乐观主义者, 骨质疏松症, 杀伤性武器), and the
/// decode finds the suffix as a word of its own.
private let sayingTags: Set<String> = ["", "l", "i"]

/// Takes the edge covering a whole run off the lattice, so that the decode
/// answers with the words inside it.
private let notWhole = EdgeRule(name: "not-whole") { context in
    context.edge.from == 0 && context.edge.to == context.characters.count ? .forbid : .keep
}

private let innerRules: [EdgeRule] = [notWhole] + readingRules

/// Whether the words found inside an entry are a phrase.
///
/// Every part has to be a dictionary word, and words of two characters or
/// more have to be at least as many as the single characters. 布尔什维克 is a
/// transliteration, and the decode finds only characters in it. A single
/// character at the end is more often a suffix than a word (纯素食者), and the
/// decode cuts 日久见人心 as 日久见人 and 心. A part as long as a phrase is
/// another entry for the same saying, as 毛出在羊身上 is inside 羊毛出在羊身上.
private func isPhrase(_ parts: [DecodedWord]) -> Bool {
    let lengths = parts.map { toCharacters($0.text).count }
    let single = lengths.filter { $0 == 1 }.count
    return parts.count > 1
        && parts.allSatisfy(\.isKnown)
        && parts.count - single >= single
        && lengths.last != 1
        && lengths.allSatisfy { $0 < shortestPhrase }
}

/// The character offsets a phrase divides at, or none.
private func sayingCutsOf(_ dictionary: PinyinDictionary, _ text: String) -> [Int] {
    let parts = decodeRun(dictionary, text, innerRules)
    if !isPhrase(parts) {
        return []
    }
    var cuts: [Int] = []
    var at = 0
    for part in parts.dropLast() {
        at += toCharacters(part.text).count
        cuts.append(at)
    }
    return cuts
}

/// 为人民服务 is `wèi rénmín fúwù`: a phrase is written by its words.
///
/// An entry of five characters or more that CompoundParts.swift would leave
/// whole is decoded again without the entry itself, and divided where that
/// decode puts its word boundaries. The readings stay the entry's own. A
/// proper noun is left alone.
///
/// The rule runs before the others, so the parts are grouped like any other
/// words: the 一个 of 一个接一个 is divided again by the measure-word rule.
let sayingParts = GroupingRule(
    name: "saying-parts",
    apply: { words, dictionary, _ in
        words.flatMap { word -> [DecodedWord] in
            let characters = toCharacters(word.text)
            if word.isProperNoun
                || !word.isKnown
                || characters.count < shortestPhrase
                || characters.count != word.reading.count
                || !sayingTags.contains(word.partOfSpeech)
                || !compoundCutsOf(dictionary, characters, word.partOfSpeech).isEmpty
            {
                return [word]
            }
            let cuts = sayingCutsOf(dictionary, word.text)
            return cuts.isEmpty ? [word] : divideAt(word, cuts)
        }
    }
)
