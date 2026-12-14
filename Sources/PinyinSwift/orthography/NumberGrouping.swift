// The port of pinyinjs's src/orthography/number-grouping.ts: numbers written in
// 汉字, and the dates they make.

/// A run of decoded words that together make one number and its unit.
///
/// It ends at the first word that carries a unit. A unit the decode wrote as a
/// word of its own ends it too: 一九八六年 decodes to 一九, 八, 六 and 年.
private func groupFrom(_ words: [DecodedWord], _ from: Int) -> [NumberWord] {
    var group: [NumberWord] = []
    var at = from
    while at < words.count {
        defer { at += 1 }
        let word = words[js: at]
        let number = word.flatMap(asNumber)
        guard let number, !(at > from && word?.separator != nil) else {
            break
        }
        group.append(number)
        if number.unit != nil {
            return group
        }
    }
    let unit = words[js: from + group.count]
    if !group.isEmpty, let unit, isUnitWord(unit) {
        return group + [NumberWord(word: unit, characters: [unit.text], unit: unit.text)]
    }
    return group
}

/// A new word over some of a group's characters and syllables.
private func part(
    _ group: [NumberWord],
    _ text: [String],
    _ reading: [Syllable],
    _ partOfSpeech: String
) -> DecodedWord {
    DecodedWord(
        text: text.joined(),
        reading: reading,
        isProperNoun: false,
        partOfSpeech: partOfSpeech,
        isKnown: group.allSatisfy { $0.word.isKnown }
    )
}

/// Recut a group into its number and its unit, or `nil` to leave it.
private func recut(_ group: [NumberWord]) -> [DecodedWord]? {
    guard let first = group[js: 0] else {
        return nil
    }
    let unit = group.jsAt(-1)?.unit
    let characters = group.flatMap(\.characters)
    let reading = group.flatMap(\.word.reading)
    guard let cut = wordLengths(characters, unit) else {
        return nil
    }
    // A word the dictionary gave whole is kept, unless it ends in a unit that
    // is always written apart or holds a rough number: 千年 and 十月 stay, and
    // 十七八 is `shíqī-bā`.
    if group.count == 1 && isKeptWhole(first.word.text, unit) && !hasHyphen(cut.parts) {
        return nil
    }
    let unitTag = group.jsAt(-1)?.word.partOfSpeech ?? ""
    var at = 0
    let words = cut.parts.enumerated().map { index, numberPart in
        let from = at
        at += numberPart.length
        var written = part(
            group,
            characters.jsSlice(from, at),
            reading.jsSlice(from, at),
            index == cut.unitAt ? unitTag : "m"
        )
        if numberPart.isHyphenated {
            written.separator = .hyphen
        }
        return written
    }
    guard var head = words[js: 0] else {
        return nil
    }
    let rest = words.jsSlice(1)
    if let separator = first.word.separator {
        head.separator = separator
    }
    return [head] + rest
}

/// 二十三号 is `èrshísān hào`, 十二月 `shí'èryuè` and 二零二六年 `èr líng èr liù
/// nián`, however the decode cut them.
///
/// Each run of words made only of number characters, ending at most in one
/// unit, is written again. A single decoded word is left alone unless it ends
/// in 号, 日 or 周.
let numberWords = GroupingRule(
    name: "number-words",
    apply: { words, _, _ in
        var grouped: [DecodedWord] = []
        var at = 0
        while at < words.count {
            let group = groupFrom(words, at)
            let replaced = group.isEmpty ? nil : recut(group)
            guard let replaced else {
                if let word = words[js: at] {
                    grouped.append(word)
                }
                at += 1
                continue
            }
            grouped.append(contentsOf: replaced)
            at += group.count
        }
        return grouped
    }
)
