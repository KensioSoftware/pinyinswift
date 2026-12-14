// The port of pinyinjs's src/orthography/address-grouping.ts: joining 老 and 小
// to the name they address.

/// The 称呼语 GB/T 16159 writes in front of a surname: 老 and 小 only.
///
/// 大 is left out because it is also an ordinary adjective in front of
/// anything at all, and it is the one that goes wrong.
let addressPrefixes: Set<String> = ["老", "小"]

/// 老王 is `Lǎo Wáng`: the prefix takes a capital of its own.
///
/// Nothing here moves a boundary; it only marks the prefix a proper noun. The
/// evidence is the surname: a one-character proper noun written straight
/// after the prefix.
let addressPrefix = GroupingRule(
    name: "address-prefix",
    apply: { words, _, _ in
        words.enumerated().map { at, word in
            if isAddressAt(words, at) {
                var proper = word
                proper.isProperNoun = true
                return proper
            }
            // The surname after the prefix, where the dictionary left it
            // unflagged.
            guard words[js: at - 1] != nil, !word.isProperNoun, isAddressAt(words, at - 1) else {
                return word
            }
            var proper = word
            proper.isProperNoun = true
            return proper
        }
    }
)

/// The common surnames the dictionary leaves unflagged that 老 and 小 address.
///
/// 老张 and 小刘. Left out are the ones that are a thing as often as a person
/// after 老 or 小: 小马 is a pony, 老汤 an old stock and 小石 a pebble.
private let addressedSurnames: Set<String> = Set(
    toCharacters("张刘周孙罗许韩董苏谭范陶程張劉孫羅許韓蘇譚")
)

/// Whether the word at a position is a prefix addressing the name after it.
private func isAddressAt(_ words: [DecodedWord], _ at: Int) -> Bool {
    guard let word = words[js: at], let next = words[js: at + 1],
        characterCount(next.text) == 1,
        next.separator == nil,
        word.separator == nil
    else {
        return false
    }
    return addressPrefixes.contains(word.text)
        && (next.isProperNoun || addressedSurnames.contains(next.text))
}

/// The money units the dictionary marks as surnames.
///
/// 毛 is the surname Máo as well as a tenth of a yuan. 五毛 is money and takes
/// no capital.
let countedUnits: Set<String> = ["毛"]

/// 五毛 is `wǔ máo`: a unit counted by the number before it is no surname.
///
/// The mirror of `addressPrefix`. The word before has to be written in
/// numerals only, so 毛泽东 and 姓毛 keep their capital.
let countedUnit = GroupingRule(
    name: "counted-unit",
    apply: { words, _, _ in
        words.enumerated().map { at, word in
            let before = words[js: at - 1]
            guard countedUnits.contains(word.text),
                word.isProperNoun,
                let before,
                toCharacters(before.text).allSatisfy({ quantityCharacters.contains($0) })
            else {
                return word
            }
            var common = word
            common.isProperNoun = false
            return common
        }
    }
)
