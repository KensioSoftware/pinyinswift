// The port of pinyinjs's src/decode/gan-frames.ts.

// Whether a 干 means "to concern", which is `gān` and is written 干 in both
// scripts.
//
// 干 has three senses: `gàn` to do (幹), `gān` dry (乾), and `gān` to concern
// (干). The dictionary stores 干 as `gàn`, and the third sense lives almost
// entirely in a handful of set frames: 这不干你的事, 干你什么事, 与你无干 and
// 干卿底事.

/// The character. 简体 and 繁體 both write the "to concern" sense this way.
let concerning = "干"

/// Whether a syllable is `gān`.
func isGan(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .g && syllable?.final == .an && syllable?.tone == .first
}

/// The pronouns a 干 frame concerns, in both scripts.
private let pronouns: Set<String> = ["你", "我", "他", "她", "它", "您", "咱", "俺"]

/// The plural suffix a pronoun can take, in both scripts.
private let plural: Set<String> = ["们", "們"]

/// What 干 + pronoun asks about in 干你什么事 and 干你屁事.
private let what: [String] = ["什么", "什麼", "啥", "屁", "鸟", "鳥"]

/// What 干卿 asks about, in 干卿何事 and 干卿底事.
private let which: Set<String> = ["何", "底", "甚"]

/// The negation in front of 无干, in both scripts.
private let without: Set<String> = ["无", "無"]

/// Where a pronoun starting at a position ends, or `nil` where none starts
/// there.
private func pronounEndingFrom(_ characters: [String], _ at: Int) -> Int? {
    if !pronouns.contains(characters[js: at] ?? "") {
        return nil
    }
    return plural.contains(characters[js: at + 1] ?? "") ? at + 2 : at + 1
}

/// Whether the text from a position spells a word.
private func spellsAt(_ characters: [String], _ at: Int, _ word: String) -> Bool {
    toCharacters(word).enumerated().allSatisfy { offset, character in
        characters[js: at + offset] == character
    }
}

/// 不干你的事 and 不干我事: 不 in front, a pronoun after, then (的)事.
private func isNotConcerning(_ characters: [String], _ at: Int) -> Bool {
    if characters[js: at - 1] != "不" {
        return false
    }
    guard var after = pronounEndingFrom(characters, at + 1) else {
        return false
    }
    if characters[js: after] == "的" {
        after += 1
    }
    return characters[js: after] == "事"
}

/// 干你什么事 and 干你屁事: a pronoun after, then what about it.
///
/// The pronoun is what separates this from 你干什么事, which is the verb.
private func isAskingWhat(_ characters: [String], _ at: Int) -> Bool {
    guard let after = pronounEndingFrom(characters, at + 1) else {
        return false
    }
    return what.contains { what in
        spellsAt(characters, after, what)
            && characters[js: after + toCharacters(what).count] == "事"
    }
}

/// 干卿何事 and 干卿底事.
private func isAskingWhich(_ characters: [String], _ at: Int) -> Bool {
    characters[js: at + 1] == "卿"
        && which.contains(characters[js: at + 2] ?? "")
        && characters[js: at + 3] == "事"
}

/// 与你无干: 无 in front, and no tagged word of 干's own after.
///
/// 毫无干劲, 无干扰 and 无干粮 hold 干劲, 干扰 and 干粮, and those carry their
/// own readings.
private func isUnconcerned(
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ at: Int
) -> Bool {
    if !without.contains(characters[js: at - 1] ?? "") {
        return false
    }
    var to = at + 2
    while to <= min(characters.count, at + 4) {
        defer { to += 1 }
        let word = characters.jsSlice(at, to).joined()
        if (dictionary.lookup(word)?.partOfSpeech ?? "") != "" {
            return false
        }
    }
    return true
}

/// Whether the 干 at a position means "to concern".
///
/// Four frames, each matched as characters: 不干你的事, 干你什么事, 干卿何事 and
/// 与你无干. A pronoun after 干 is not enough on its own, because 你干你的事 is
/// `gàn`. 不 in front or a question after is what makes it the other sense.
func isConcerningAt(_ dictionary: PinyinDictionary, _ characters: [String], _ at: Int) -> Bool {
    if characters[js: at] != concerning {
        return false
    }
    return isNotConcerning(characters, at)
        || isAskingWhat(characters, at)
        || isAskingWhich(characters, at)
        || isUnconcerned(dictionary, characters, at)
}
