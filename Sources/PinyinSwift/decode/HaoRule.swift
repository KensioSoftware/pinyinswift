// The port of pinyinjs's src/decode/hao-rule.ts.

// Whether a 好学 is studious (`hào xué`, the dictionary's reading) or easy to
// learn (`hǎo xué`). What decides it is what the 好学 is said of.

/// The word, in both scripts.
private let studious: Set<String> = ["好学", "好學"]

/// The characters that close the name of a language: 德语, 拉丁语, 中文.
private let languageEndings: Set<String> = ["语", "語", "文"]

/// The character a reduplicated 好好 repeats.
private let good = "好"

/// Whether the 好学 starting at a position is said of a language, or is the
/// second 好 of 好好.
private func isEasyToLearnAt(_ context: EdgeContext, _ at: Int) -> Bool {
    if context.characters[js: at - 1] == good {
        return true
    }
    return wordsEndingAt(context, at).contains { word in
        toCharacters(word).count > 1
            && languageEndings.contains(toCharacters(word).jsAt(-1) ?? "")
    }
}

/// 好学 taken apart where it means easy to learn.
///
/// 德语好学吗 came out `hào xué`. Taking the edge away leaves 好 and 学 to their
/// own readings. 聪明好学 is said of a person and keeps the word.
let easyHao = EdgeRule(name: "easy-hao") { context in
    let edge = context.edge
    return studious.contains(edge.text) && isEasyToLearnAt(context, edge.from)
        ? .forbid
        : .keep
}
