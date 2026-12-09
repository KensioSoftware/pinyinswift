// The port of pinyinjs's src/decode/dry-gan-frames.ts.

// Whether a 干 standing alone means "dry", which is `gān` and is written 乾 in
// 繁體.
//
// The dictionary stores 干 as `gàn`, to do, and a word settles most of the dry
// ones: 干燥, 干净, 饼干, 晒干. A lone 干 is the verb far more often, so the
// default stands, and these frames are where the sentence says otherwise.

/// The character. 繁體 writes the dry sense 乾 and the verb 幹, so only the 简体
/// is ambiguous.
private let dry = "干"

/// The 又 of 又干又冷, the "both … and" frame.
private let both = "又"

/// 又干又冷 and 又冷又干.
///
/// The 又 straight after 干 is what separates 又干又冷 from 他又干了一天, which
/// is the verb.
private func isBothAnd(_ characters: [String], _ at: Int) -> Bool {
    if characters[js: at - 1] != both {
        return false
    }
    if characters[js: at + 1] == both {
        return true
    }
    if characters[js: at - 3] == both {
        return true
    }
    return listBreak.contains(characters[js: at - 2] ?? "") && characters[js: at - 4] == both
}

/// 很干 and 太干了: a degree word in front.
private func isGraded(_ characters: [String], _ at: Int) -> Bool {
    if characters[js: at + 1] == "得" {
        return false
    }
    for degree in dryGanDegree {
        if spellsBefore(characters, at, degree) {
            return true
        }
    }
    return false
}

/// 拧干 and 晾不干: a drying verb in front, with 不 or 得 between.
private func isDriedBy(_ characters: [String], _ at: Int) -> Bool {
    let before = characters[js: at - 1] ?? ""
    if drying.contains(before) {
        return true
    }
    return potential.contains(before) && drying.contains(characters[js: at - 2] ?? "")
}

/// 一条干毛巾: a measure word in front and a noun after.
private func isCountedThing(
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ at: Int
) -> Bool {
    if !measures.contains(characters[js: at - 1] ?? "") {
        return false
    }
    var to = min(characters.count, at + 4)
    while to > at + 1 {
        defer { to -= 1 }
        let word = characters.jsSlice(at + 1, to).joined()
        let tag = dictionary.lookup(word)?.partOfSpeech ?? ""
        if tag != "" {
            return tag.jsHasPrefix("n")
        }
    }
    return false
}

/// Whether a tagged word of more than one character starts at the 干.
///
/// 很干练 is capable and 一条干渠 is a canal, and a word the dictionary tags
/// keeps its own reading. 干了 and 干啥 are held untagged and do not count:
/// 衣服干了 is dry.
private func startsTaggedWord(
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ at: Int
) -> Bool {
    var to = min(characters.count, at + 4)
    while to > at + 1 {
        defer { to -= 1 }
        let word = characters.jsSlice(at, to).joined()
        if (dictionary.lookup(word)?.partOfSpeech ?? "") != "" {
            return true
        }
    }
    return false
}

/// Whether the 干 at a position means "dry".
///
/// Five frames: 又干又冷, a degree word in front (很干), a drying verb in front
/// (拧干), a measure word and a noun around it (一条干毛巾), and a wet thing as
/// its subject (衣服还没干).
func isDryAt(_ dictionary: PinyinDictionary, _ characters: [String], _ at: Int) -> Bool {
    if characters[js: at] != dry || startsTaggedWord(dictionary, characters, at) {
        return false
    }
    return isBothAnd(characters, at)
        || isGraded(characters, at)
        || isDriedBy(characters, at)
        || isCountedThing(dictionary, characters, at)
        || isWetThingDrying(characters, at)
}
