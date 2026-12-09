// The port of pinyinjs's src/decode/sandhi-tones.ts.
//
// Which tone 一 and 不 take, and when a 一 is being counted rather than said.

/// The 汉字 一.
let yiCharacter = "一"

/// The 汉字 不.
let buCharacter = "不"

/// Whether a syllable is 一.
///
/// Answered from the 汉字 where the caller has one, and from the spelling
/// where it does not: 医, 依, 衣 and 伊 are all `yī` and none of them changes
/// tone.
func isYi(_ syllable: Syllable, _ character: String? = nil) -> Bool {
    character == nil
        ? syllable.initial == .zero && syllable.final == .i
        : character == yiCharacter
}

/// Whether a syllable is 不, read on the same terms as `isYi`: 部, 布, 步 and
/// 埠 are all `bù` and none of them flattens.
func isBu(_ syllable: Syllable, _ character: String? = nil) -> Bool {
    character == nil
        ? syllable.initial == .b && syllable.final == .u
        : character == buCharacter
}

/// The tone 一 takes before a given following tone.
///
/// Fourth tone flattens it to second; anything else raises it to fourth.
/// Before a neutral tone or at the end of a phrase it keeps its first tone.
func yiToneBefore(_ following: Tone?) -> Tone {
    if following == nil || following == .neutral {
        return .first
    }
    return following == .fourth ? .second : .fourth
}

/// The numeral words a 一 can be the last digit of, toneless.
///
/// 亿 is deliberately absent: 意, 议, 义 and 議 all read `yì` and precede a
/// 一 that really is counting.
let numeralWords: Set<String> = ["shi", "bai", "qian", "wan"]

/// The words that carry a number on past a 一, so that it is still counting:
/// 一百一十's second 一 counts the ten.
let continuesNumber: Set<String> = numeralWords.union(["ling"])

/// The ordinal prefix 第.
let ordinalPrefix = "di"

/// The 汉字 `numeralWords` names, in both scripts and with the 大写 banking
/// forms. The spellings are ambiguous (是 is `shi`) and the characters are not.
let numeralCharacters: Set<String> = [
    "十",
    "百",
    "千",
    "万",
    "萬",
    "拾",
    "佰",
    "仟",
    "廿",
    "卅",
]

/// The 汉字 `continuesNumber` names.
let continuesNumberCharacters: Set<String> = numeralCharacters.union(["零", "〇"])

/// The ordinal prefix as it is written.
let ordinalCharacter = "第"

/// Whether a 一 is counting something, which is the only time it takes sandhi.
///
/// Not counting: the last digit of a larger number (十一月, 二十一岁) and a 一
/// that ends an ordinal (第一个). Answered from the characters wherever the
/// caller has them and from the spellings where it does not, each side on its
/// own.
func isCounting(_ syllables: [Syllable], _ at: Int, _ characters: [String?] = []) -> Bool {
    let spelt = { (index: Int) -> String in
        guard let syllable = syllables[js: index] else {
            return ""
        }
        return writeSyllableSpelling(syllable)
    }
    let before: String? = characters[js: at - 1] ?? nil
    let after: String? = characters[js: at + 1] ?? nil
    let continues =
        after == nil
        ? continuesNumber.contains(spelt(at + 1))
        : continuesNumberCharacters.contains(after!)
    if before == nil
        ? spelt(at - 1) == ordinalPrefix
        : before == ordinalCharacter
    {
        return continues
    }
    if before == nil
        ? !numeralWords.contains(spelt(at - 1))
        : !numeralCharacters.contains(before!)
    {
        return true
    }
    return continues
}
