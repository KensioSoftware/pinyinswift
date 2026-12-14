// The port of pinyinjs's src/orthography/name-chains.ts: the one-character
// parts of a divided proper noun.
//
// CC-CEDICT capitalises each abbreviated name in a larger one: 京广铁路 is
// `[Jing1 Guang3 Tie3 lu4]` and 抗日战争 `[Kang4 Ri4 Zhan4 zheng1]`. Cut at
// every capital, those come out a character at a time. GB/T 16159-2012 5.6
// joins abbreviated names that stand side by side with a hyphen (`Jīng-Zàng
// Gāosù Gōnglù`, `Hù-Níng-Háng Dìqū`), and a verb and its object are one word.

/// The characters that abbreviate a country, a continent, a province or a
/// city, and the four directions, in both scripts.
///
/// Two of them side by side are two names: 中美 is China and America, 京沪
/// Beijing and Shanghai, 东西 east and west.
let abbreviatedNames: Set<String> = Set(
    toCharacters(
        "中美英法德俄日韩韓朝越印巴澳加意西葡荷比瑞奥奧波捷匈希土以伊埃泰缅緬蒙新马馬菲欧歐亚亞非拉苏蘇太"
            + "京津沪滬渝冀晋晉辽遼吉黑浙皖闽閩赣贛鲁魯豫鄂湘粤粵桂琼瓊川蜀贵貴黔云雲滇藏陕陝秦甘陇隴青宁寧"
            + "港台臺杭穗蓉汉漢广廣深厦廈九哈包兰蘭昆沈瀋宝寶成同蒲胶膠济濟平绥綏"
            + "东東南北"
    )
)

/// The generic terms one character long that a name is written apart from.
private let generics: Set<String> = Set(
    toCharacters("江河湖海山岛島峰洋湾灣县縣市省区區州镇鎮乡鄉村港关關桥橋")
)

/// Whether a word is one character with one syllable.
private func isSingle(_ word: DecodedWord) -> Bool {
    toCharacters(word.text).count == 1 && word.reading.count == 1
}

/// Cut an abbreviated name off the front of a part that follows another.
///
/// CC-CEDICT writes 青藏高原 `[Qing1 Zang4 gao1 yuan2]` and 黄河流域 `[Huang2
/// He2 liu2 yu4]`, with no capital on the generic. Where the part after a
/// single character opens with an abbreviated name or a generic and the rest
/// of it is a word, the two are divided.
private func openedBy(_ parts: [DecodedWord], _ dictionary: PinyinDictionary) -> [DecodedWord] {
    parts.enumerated().flatMap { at, part -> [DecodedWord] in
        let before = parts[js: at - 1]
        let characters = toCharacters(part.text)
        let first = characters[js: 0] ?? ""
        let rest = characters.jsSlice(1)
        guard let before, isSingle(before), rest.count >= 2,
            abbreviatedNames.contains(first) || generics.contains(first),
            dictionary.lookup(rest.joined()) != nil
        else {
            return [part]
        }
        return splitAt(part, 1).map { [$0.0, $0.1] } ?? [part]
    }
}

/// Write a run of one-character parts as the standard writes it.
///
/// Abbreviated names take hyphens. A name and its generic stay two words. Any
/// other run is one word: 抗日 in 抗日战争 and 两伊 in 两伊战争.
private func writeChain(_ chain: [DecodedWord]) -> [DecodedWord] {
    guard let head = chain.first, chain.count > 1 else {
        return chain
    }
    let rest = chain.jsSlice(1)
    if chain.allSatisfy({ abbreviatedNames.contains($0.text) }) {
        return [head]
            + rest.map { part in
                var hyphenated = part
                hyphenated.separator = .hyphen
                return hyphenated
            }
    }
    if rest.count == 1 && generics.contains(rest[0].text) {
        return chain
    }
    return [joinAll(head, rest)]
}

/// The parts of a divided name, with its one-character parts written as
/// hyphenated names, a name and generic, or one word.
func chained(_ parts: [DecodedWord], _ dictionary: PinyinDictionary) -> [DecodedWord] {
    var written: [DecodedWord] = []
    var chain: [DecodedWord] = []
    for part in openedBy(parts, dictionary) {
        if isSingle(part) {
            chain.append(part)
            continue
        }
        written += writeChain(chain) + [part]
        chain = []
    }
    return written + writeChain(chain)
}

/// The parts a proper noun divides into at its stated boundaries.
///
/// A person's surname and given name are one character each as often as not.
/// Anything else that short is an abbreviated name, and `chained` writes it.
func nameParts(
    _ word: DecodedWord,
    _ boundaries: [Int],
    _ dictionary: PinyinDictionary
) -> [DecodedWord] {
    let divided = divideAt(word, boundaries)
    return isPersonalName(word, boundaries) ? divided : chained(divided, dictionary)
}
