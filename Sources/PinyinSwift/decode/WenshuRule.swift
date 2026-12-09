// The port of pinyinjs's src/decode/wenshu-rule.ts: the 文 that closes a
// language name, and not the 文 of 文书 *a document*.
//
// 中文书 is a book in Chinese. 文书 is a word and 中 is cheap on its own, so
// 中 + 文书 cost less than 中文 + 书 and the decode came out `zhōng wénshū`.

/// The word, in both scripts.
private let wenshu: Set<String> = ["文书", "文書"]

/// The language names that end in 文, in both scripts.
///
/// Listed rather than read off the dictionary, because plenty of words ending
/// in 文 are not followed by 书 as a book: 公文书 is an official document either
/// way.
private let languages: Set<String> = [
    "中文",
    "英文",
    "日文",
    "法文",
    "德文",
    "俄文",
    "韩文",
    "韓文",
    "外文",
    "汉文",
    "漢文",
    "藏文",
    "蒙文",
    "越文",
    "泰文",
]

/// 文书 taken apart where its 文 closes a language name.
///
/// Taking the edge away leaves the 文 to the language and the 书 to itself, so
/// 有很多中文书 reads `yǒu hěn duō Zhōngwén shū`.
let languageWenshu = EdgeRule(
    name: "language-wenshu",
    verdictFor: { context in
        let edge = context.edge
        let characters = context.characters
        return wenshu.contains(edge.text)
            && edge.from > 0
            && languages.contains(characters.jsSlice(edge.from - 1, edge.from + 1).joined())
            ? .forbid
            : .keep
    }
)
