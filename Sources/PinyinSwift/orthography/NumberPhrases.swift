// The port of pinyinjs's src/orthography/number-phrases.ts: fractions,
// decimals and the words a number counts.
//
// GB/T 16159-2012 6.1.5.1 writes 二分之一 `èr fēn zhī yī`, 五又四分之三 `wǔ
// yòu sì fēn zhī sān` and 三点一四一六 `sān diǎn yī sì yī liù`: every part of
// a fraction is a word, and the digits after 点 are read out one by one.

/// How many words from a position are written only in the characters of a
/// fraction or a decimal, each read one syllable to the character.
private func phraseLengthAt(_ words: [DecodedWord], _ from: Int) -> Int {
    var at = from
    while at < words.count {
        let word = words[at]
        let characters = toCharacters(word.text)
        if word.reading.count != characters.count
            || !characters.allSatisfy({ phraseCharacters.contains($0) })
        {
            break
        }
        at += 1
    }
    return at - from
}

/// 二分之一 is `èr fēn zhī yī` and 三点一四 `sān diǎn yī sì`.
///
/// Runs after `numberWords` and writes the whole phrase again from its
/// characters, so nothing that rule did to the digits after a point is kept.
let fractionsAndDecimals = GroupingRule(
    name: "fractions-and-decimals",
    apply: { words, _, _ in
        var grouped: [DecodedWord] = []
        var at = 0
        while at < words.count {
            let length = phraseLengthAt(words, at)
            let covered = words.jsSlice(at, at + length)
            let characters = covered.flatMap { toCharacters($0.text) }
            let parts = length == 0 ? nil : (fractionParts(characters) ?? decimalParts(characters))
            guard let parts else {
                grouped.append(words[at])
                at += 1
                continue
            }
            grouped += rewritten(covered, parts)
            at += length
        }
        return grouped
    }
)
