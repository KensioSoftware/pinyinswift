// The port of pinyinjs's src/decode/li-frames.ts.

// Whether a 里 standing alone means "in, inside", which 繁體 writes 裡.
//
// `lǐ` is the unit of distance and the neighbourhood, written 里 in both
// scripts (公里, 邻里), and also the locative after a noun, written 裡
// (鏡子裡). The character table takes 里 by default and converts the locative
// words it knows whole. A 里 the decode leaves as a word of its own is the
// locative unless a number comes before it.

/// The 繁體 form of the locative.
private let inside = "裡"

/// What can come before a 里 that counts distance, in both scripts.
private let counting = Set(
    "〇零一二三四五六七八九十百千万萬两兩廿几幾数數多来來余餘半".unicodeScalars.map { ExactString(String($0)) })

/// Transliteration syllables that come before a 里 in a foreign name.
private let nameBefore = Set(
    "克布特鲍胡恩夏埃尤荷齐弗杰诺莫默奥艾迪阿伊佩塞贝哈帕茨维格".unicodeScalars.map { ExactString(String($0)) })

/// Transliteration syllables that come after a 里 in a foreign name.
private let nameAfter = Set(
    "斯埃玛奥科希约马奇尔亚诺娜莎欧达雅菲普曼温".unicodeScalars.map { ExactString(String($0)) })

/// Whether a set holds a character that may be missing.
private func has(_ set: Set<ExactString>, _ character: String?) -> Bool {
    character.map { set.contains(ExactString($0)) } ?? false
}

/// Whether two characters are a word of their own, which the name syllables
/// are not: 坦克 and 表格 are nouns.
private func isWord(_ dictionary: PinyinDictionary, _ characters: [String]) -> Bool {
    characters.count == 2 && dictionary.lookup(characters.joined()) != nil
}

/// Whether a 里 sits inside a foreign name, between syllables that make no
/// word with what is either side of them.
private func isInName(_ dictionary: PinyinDictionary, _ characters: [String], _ at: Int) -> Bool {
    (has(nameBefore, characters[js: at - 1])
        && !isWord(dictionary, characters.jsSlice(at - 2, at)))
        || (has(nameAfter, characters[js: at + 1])
            && !isWord(dictionary, characters.jsSlice(at + 1, at + 3)))
}

/// Whether the 里 at a position means "in, inside". A 里 with nothing before
/// it in the run is left alone.
private func isInsideAt(_ dictionary: PinyinDictionary, _ characters: [String], _ at: Int) -> Bool {
    guard let before = characters[js: at - 1] else {
        return false
    }
    return !counting.contains(ExactString(before)) && !isInName(dictionary, characters, at)
}

/// Write 裡 where a 里 standing alone means "in, inside".
///
/// Only a choice that names 裡 as a rival is touched, which confines this to
/// 简→繁. See ``isInsideAt(_:_:_:)``.
func writeInside(
    _ choices: [ScriptChoice],
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ from: Int
) -> [ScriptChoice] {
    guard choices.count == 1, let choice = choices.first,
        choice.alternatives.contains(where: { $0.isIdentical(to: inside) }),
        isInsideAt(dictionary, characters, from)
    else {
        return choices
    }
    return [
        ScriptChoice(
            from: choice.from,
            to: inside,
            evidence: .reading,
            alternatives: ([choice.to] + choice.alternatives).filter { !$0.isIdentical(to: inside) }
        )
    ]
}
