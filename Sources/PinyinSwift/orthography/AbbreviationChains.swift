// The port of pinyinjs's src/orthography/abbreviation-chains.ts: abbreviated
// place names side by side before a route or a region.
//
// GB/T 16159-2012 5.6 writes 沪宁杭地区 `Hù-Níng-Háng Dìqū`, 浙赣线 `Zhè-Gàn
// Xiàn` and 京藏高速公路 `Jīng-Zàng Gāosù Gōnglù`. The dictionary holds the
// commonest of these whole (京广铁路, 青藏高原), and `namePartsRule` writes
// those. The rest decode a character or two at a time with no capital, and 藏
// as `cáng`, to hide.

/// The longest chain, in characters: 陕甘宁, and 京津冀鲁 for good measure.
private let longestChain = 4

/// How many words from a position make a chain of abbreviated names before a
/// route generic, or 0.
private func chainLengthAt(_ words: [DecodedWord], _ from: Int) -> Int {
    var characters = 0
    var at = from
    while at < words.count {
        let word = words[at]
        let added = toCharacters(word.text)
        if word.reading.count != added.count
            || (at > from && word.separator != nil)
            || !added.allSatisfy({ placeAbbreviations.contains($0) })
        {
            break
        }
        characters += added.count
        at += 1
    }
    let isChain =
        characters >= 2
        && characters <= longestChain
        && routeGenerics.contains(words[js: at]?.text ?? "")
    return isChain ? at - from : 0
}

/// The syllable an abbreviated name is read with. A reading the caller
/// asserted is kept.
private func nameReading(_ character: String, _ decoded: Syllable?, _ isHinted: Bool) -> [Syllable]
{
    let listed = isHinted ? nil : nameReadings[character]
    let syllable = listed.map { readSyllable($0) } ?? decoded
    return syllable.map { [$0] } ?? []
}

/// The names of a chain, one word each with a hyphen between them.
private func chainOf(_ covered: [DecodedWord], _ isHinted: (Int) -> Bool) -> [DecodedWord] {
    let characters = covered.flatMap { toCharacters($0.text) }
    let reading = covered.flatMap(\.reading)
    let separator = covered.first?.separator
    return characters.enumerated().map { at, character in
        var name = DecodedWord(
            text: character,
            reading: nameReading(character, reading[js: at], isHinted(at)),
            isProperNoun: true,
            partOfSpeech: "ns",
            isKnown: true
        )
        if at > 0 {
            name.separator = .hyphen
        } else if let separator {
            name.separator = separator
        }
        return name
    }
}

/// 京藏高速公路 is `Jīng-Zàng Gāosù Gōnglù`.
///
/// Two to four abbreviated names in a row, then a route or a region. Each name
/// takes a capital and a hyphen, and so does each word of the generic: it is
/// part of the name of the road.
///
/// A name whose reading the caller asserted keeps that reading and still takes
/// its capital and hyphen, as a hinted word of `listedName` does.
let abbreviationChains = GroupingRule(
    name: "abbreviation-chains",
    apply: { words, _, context in
        let hinted = context?.hinted ?? []
        var grouped: [DecodedWord] = []
        var at = 0
        var offset = 0
        while at < words.count {
            let length = chainLengthAt(words, at)
            if length == 0 {
                grouped.append(words[at])
                offset += characterCount(words[at].text)
                at += 1
                continue
            }
            let start = offset
            let chain = chainOf(words.jsSlice(at, at + length)) { position in
                hinted.contains(start + position)
            }
            grouped += chain
            offset += chain.count
            at += length
            while let generic = words[js: at], routeGenerics.contains(generic.text) {
                var proper = generic
                proper.isProperNoun = true
                grouped.append(proper)
                offset += characterCount(generic.text)
                at += 1
            }
        }
        return grouped
    }
)
