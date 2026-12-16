// The port of pinyinjs's src/orthography/prefixes.ts: the one-syllable
// prefixes written solid with the noun after them.

/// The prefixes, in both scripts: 副 *deputy*, 非 *non-* and 反 *anti-*.
///
/// GB/T 16159-2012 5.5 lists 副, 总, 非, 反, 超, 老, 阿, 可, 无 and 半. The
/// dictionary holds the common words each makes (副部长, 非金属, 超声波).
/// These three are the ones that are seldom anything else before a noun. 总 is
/// also *always*, 老 *old*, 无 *to lack* and 半 *half*, each a word of its own
/// in front of a noun.
private let prefixCharacters: Set<String> = ["副", "非", "反"]

/// The words whose last character puts a measure word after them: 这副眼镜.
private let pointing: Set<String> = Set(toCharacters("这這那哪每几幾半"))

/// Whether a word counts what follows, making a 副 after it the measure word
/// of 一副手套 and 这副眼镜.
///
/// A number is numerals throughout. 星期一 ends in one and counts nothing, so
/// 星期一副总工程师来访 keeps its deputy.
private func isCounting(_ before: DecodedWord?) -> Bool {
    let characters = toCharacters(before?.text ?? "")
    return pointing.contains(characters.jsAt(-1) ?? "")
        || (!characters.isEmpty && characters.allSatisfy { quantityCharacters.contains($0) })
}

/// What closes the frame 非…不可, *must*: 非证明这点不可 negates nothing.
private let must: Set<String> = ["不可", "不行", "不成"]
private let fei = "非"

/// The tag prefixes jieba gives a noun and an adjective.
private let nounTag = "n"
private let adjectiveTag = "a"

/// Whether a 非 is the *is not* of a saying, as in 客气非朋友 and
/// 有恩不报非丈夫.
///
/// The noun closes the run, and the word in front of 非 is a noun or an
/// adjective, the subject of the saying. A verb or a preposition in front
/// takes 非 and its noun as an object (招收非会员), and the prefix is kept.
private func isCopula(_ before: DecodedWord?, _ rest: [DecodedWord]) -> Bool {
    let tag = before?.partOfSpeech ?? ""
    return rest.isEmpty && (tag.jsHasPrefix(nounTag) || tag.jsHasPrefix(adjectiveTag))
}

/// Whether a word is a prefix on the noun after it.
///
/// The noun has to be a common noun of two characters or more. A single
/// character after 非 or 反 is as often a clause (非人所能).
private func isPrefixOf(
    _ word: DecodedWord, _ noun: DecodedWord, _ before: DecodedWord?, _ rest: [DecodedWord]
) -> Bool {
    if word.text == fei && (rest.contains { must.contains($0.text) } || isCopula(before, rest)) {
        return false
    }
    return prefixCharacters.contains(word.text)
        && word.reading.count == 1
        && noun.separator == nil
        && noun.isKnown
        && !noun.isProperNoun
        && noun.partOfSpeech.jsHasPrefix(nounTag)
        && toCharacters(noun.text).count > 1
        && !isCounting(before)
}

/// 副总工程师 is `fùzǒnggōngchéngshī` and 非业务人员 `fēiyèwù rényuán`.
///
/// The prefix joins the word after it and no more, so a compound already
/// divided keeps its other words: 反弹道导弹 is `fǎndàndào dǎodàn`.
let prefixesJoined = GroupingRule(
    name: "prefixes",
    apply: { words, _, _ in
        var grouped: [DecodedWord] = []
        var at = 0
        while at < words.count {
            let word = words[at]
            if let noun = words[js: at + 1],
                isPrefixOf(word, noun, words[js: at - 1], words.jsSlice(at + 2))
            {
                // The noun's flags carry, since the prefix makes a noun of a
                // noun.
                var joined = join(word, noun)
                joined.partOfSpeech = noun.partOfSpeech
                grouped.append(joined)
                at += 2
                continue
            }
            grouped.append(word)
            at += 1
        }
        return grouped
    }
)
