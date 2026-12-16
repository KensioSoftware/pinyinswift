// The port of pinyinjs's src/orthography/closing-le.ts: the 了 that closes a
// clause, which GB/T 16159 6.1.2.2 writes apart.

/// Whether a word is one character read as one toneless syllable.
func isToneless(_ word: DecodedWord, _ initial: Initial, _ final: Final) -> Bool {
    guard word.reading.count == 1, let syllable = word.reading.first else {
        return false
    }
    return syllable.initial == initial && syllable.final == final && syllable.tone == .neutral
}

/// Whether a word is 了 read `le`.
func isLe(_ word: DecodedWord) -> Bool {
    word.text == "了" && isToneless(word, .l, .e)
}

/// The words a sentence-final 了 can stand in front of, in both scripts.
///
/// 你吃了吗 and 你吃了没有 end on a modal particle or a tag question, and the
/// 了 before it is the sentence-final one: 听明白了吗 is `Tīng míngbai le ma`.
private let closingWords: Set<String> = Set(
    "吗 嗎 吧 呢 啊 呀 嘛 啦 哦 喔 呗 唄 么 麼 没 沒 没有 沒有 不"
        .split(separator: " ").map(String.init))

/// Where the 了 that closes a clause is, or -1.
///
/// GB/T 16159 6.1.2.1 attaches 了 to its verb, and 6.1.2.2 writes apart a 了
/// at the end of a sentence, which is the modal particle as well: 我了解了 is
/// `Wǒ liǎojiě le`, and 他看了三本书 keeps `kànle`. The standard does the same
/// before a comma (有的人死了， is `Yǒude rén sǐ le,`).
///
/// A 了 with closing words after it closes its clause wherever the run stands.
/// A 了 that ends its run closes one where the caller says a clause ends there.
func closingLeIn(_ words: [DecodedWord], _ endsClause: Bool) -> Int {
    var at = words.count - 1
    while at >= 0 && closingWords.contains(words[at].text) {
        at -= 1
    }
    guard let word = words[js: at], isLe(word) else {
        return -1
    }
    return at < words.count - 1 || endsClause ? at : -1
}
