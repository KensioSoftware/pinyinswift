// The port of pinyinjs's src/orthography/word-list.ts.

/// How GB/T 16159 writes a word that no rule gets right.
///
/// `parts` are the 简体 characters of each written word, in order, and
/// concatenate back to `word` exactly.
struct SpacedWord: Sendable {
    let word: String
    let parts: [String]
    /// Which clause of the standard, and why no rule can reach it.
    let reason: String
}

/// Words whose written spacing has to be listed rather than derived.
///
/// Keep this small: anything a rule can reach belongs in a rule. Entries are
/// the standard's own worked examples. A single part forces the opposite of a
/// split: 中国人 is decoded as 中国 + 人 and written as one word.
let spacedWords: [SpacedWord] = [
    // ── 6.1.3 数词和量词分写 ──────────────────────────────────
    SpacedWord(
        word: "一个",
        parts: ["一", "个"],
        reason: "Numeral and measure word are written separately."
    ),
    SpacedWord(
        word: "一天",
        parts: ["一", "天"],
        reason: "Numeral and measure word are written separately."
    ),
    SpacedWord(
        word: "两个",
        parts: ["两", "个"],
        reason: "Numeral and measure word are written separately."
    ),
    SpacedWord(
        word: "几个",
        parts: ["几", "个"],
        reason: "Numeral and measure word are written separately."
    ),

    // ── 6.2.3 否定副词分写 ──────────────────────────────────
    SpacedWord(
        word: "不是",
        parts: ["不", "是"],
        reason:
            "The negative adverb is written apart from what it negates. jieba tags this `c`, the same tag it gives 不但, which is written together."
    ),
    SpacedWord(
        word: "不好",
        parts: ["不", "好"],
        reason: "The negative adverb is written apart from what it negates."
    ),
    SpacedWord(
        word: "不对",
        parts: ["不", "对"],
        reason: "The negative adverb is written apart from what it negates."
    ),

    // ── 6.3.1 专名和通名分写 ──────────────────────────────────
    SpacedWord(
        word: "黄河",
        parts: ["黄", "河"],
        reason:
            "Proper name and generic term are written separately and both capitalised. No rule reaches a two-character name: 青海 is Qīnghǎi and 上海 is Shànghǎi."
    ),
    SpacedWord(
        word: "长江",
        parts: ["长", "江"],
        reason: "Proper name and generic term are written separately."
    ),
    SpacedWord(
        word: "泰山",
        parts: ["泰", "山"],
        reason: "Proper name and generic term are written separately."
    ),
    SpacedWord(
        word: "华山",
        parts: ["华", "山"],
        reason: "Proper name and generic term are written separately."
    ),
    SpacedWord(
        word: "珠江",
        parts: ["珠", "江"],
        reason: "Proper name and generic term are written separately."
    ),

    // ── 6.3.4 国名、民族名加"人"连写 ────────────────────────
    SpacedWord(
        word: "中国人",
        parts: ["中国人"],
        reason:
            "A nationality is written as one word. The decode splits it into 中国 and 人 because that is the likelier segmentation, and no suffix tag marks 人."
    ),
    SpacedWord(
        word: "美国人",
        parts: ["美国人"],
        reason: "A nationality is written as one word."
    ),
    SpacedWord(
        word: "外国人",
        parts: ["外国人"],
        reason: "A nationality is written as one word."
    ),

    // ── 6.2.2 动词与补语，补语是动词的分写 ──────────────────
    SpacedWord(
        word: "还给",
        parts: ["还", "给"],
        reason:
            "A verb is written apart from a complement that is itself a verb. Not reachable by tag: 开会 and 睡觉 are also verb pairs and are written together."
    ),
]

/// The table keyed by word. A repeated word keeps its last parts, as a `Map`
/// built from pairs does.
let spacedWordForms: [String: [String]] = Dictionary(
    spacedWords.map { ($0.word, $0.parts) },
    uniquingKeysWith: { _, last in last }
)

/// The longest word in the table, which bounds how far a scan has to look.
let longestSpacedWord: Int = ([0] + spacedWords.map { characterCount($0.word) }).max()!
