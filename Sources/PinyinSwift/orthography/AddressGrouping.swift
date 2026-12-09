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
            let next = words[js: at + 1]
            guard addressPrefixes.contains(word.text),
                let next,
                next.isProperNoun,
                characterCount(next.text) == 1,
                next.separator == nil
            else {
                return word
            }
            var proper = word
            proper.isProperNoun = true
            return proper
        }
    }
)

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
