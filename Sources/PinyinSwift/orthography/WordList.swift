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
    /// Whether the entry is a name divided from its generic, which holds only
    /// where the name stands alone. 长江 is `Cháng Jiāng`, and the 长江 of
    /// 长江大桥 is the specific of a larger name and is written `Chángjiāng
    /// Dàqiáo`.
    let isName: Bool

    init(word: String, parts: [String], reason: String, isName: Bool = false) {
        self.word = word
        self.parts = parts
        self.reason = reason
        self.isName = isName
    }
}

/// Words whose written spacing has to be listed rather than derived.
///
/// Keep this small: anything a rule can reach belongs in a rule. Entries are
/// the standard's own worked examples. A single part forces the opposite of a
/// split: 中国人 is decoded as 中国 + 人 and written as one word.
let spacedWords: [SpacedWord] = [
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
            "Proper name and generic term are written separately and both capitalised. No rule reaches a two-character name: 青海 is Qīnghǎi and 上海 is Shànghǎi.",
        isName: true
    ),
    SpacedWord(
        word: "长江",
        parts: ["长", "江"],
        reason: "Proper name and generic term are written separately.",
        isName: true
    ),
    SpacedWord(
        word: "泰山",
        parts: ["泰", "山"],
        reason: "Proper name and generic term are written separately.",
        isName: true
    ),
    SpacedWord(
        word: "华山",
        parts: ["华", "山"],
        reason: "Proper name and generic term are written separately.",
        isName: true
    ),
    SpacedWord(
        word: "珠江",
        parts: ["珠", "江"],
        reason: "Proper name and generic term are written separately.",
        isName: true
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

    // ── 5.6 并列的词、语素之间用连接号 ──────────────────────
    SpacedWord(
        word: "中小学",
        parts: ["中", "-小学"],
        reason:
            "Middle and primary schools, two words sharing 学. A part that opens with a hyphen is joined to the part before it with one."
    ),
    SpacedWord(
        word: "中小學",
        parts: ["中", "-小學"],
        reason: "The 繁體 form."
    ),
    SpacedWord(
        word: "人机对话",
        parts: ["人", "-机", "对话"],
        reason: "Man and machine, side by side."
    ),
    SpacedWord(
        word: "陆海空军",
        parts: ["陆", "-海", "-空军"],
        reason: "Army, navy and air force, sharing 军."
    ),
    SpacedWord(
        word: "陸海空軍",
        parts: ["陸", "-海", "-空軍"],
        reason: "The 繁體 form."
    ),
    SpacedWord(
        word: "辩证唯物主义",
        parts: ["辩证", "-唯物", "主义"],
        reason: "Dialectical and materialist, side by side."
    ),
    SpacedWord(
        word: "长三角",
        parts: ["长", "-三角"],
        reason: "An abbreviation of 长江三角洲, with the hyphen 5.6 gives one."
    ),
    SpacedWord(
        word: "珠三角",
        parts: ["珠", "-三角"],
        reason: "An abbreviation of 珠江三角洲."
    ),

    // ── 6.1.5.5 代表月日的数词，中间加连接号 ────────────────
    SpacedWord(
        word: "五四",
        parts: ["五", "-四"],
        reason: "The fourth of May 1919. The numerals of a date take a hyphen."
    ),
    SpacedWord(
        word: "九一八",
        parts: ["九", "-一", "-八"],
        reason: "The eighteenth of September 1931."
    ),

    // ── 6.1.9.1 结构助词“之”分写 ────────────────────────────
    SpacedWord(
        word: "之一",
        parts: ["之", "一"],
        reason: "The particle 之 is written apart. 之后 and 之间 are words of their own and stay whole."
    ),

    // ── 6.1.1 词 ───────────────────────────────────────────
    SpacedWord(
        word: "在理",
        parts: ["在理"],
        reason:
            "One word, *reasonable*. Only the full tier holds it, as a phrase, and the decode reads 在 and 理 as words of their own."
    ),

]

/// The table keyed by word. A repeated word keeps its last parts, as a `Map`
/// built from pairs does.
let spacedWordForms: [String: [String]] = Dictionary(
    spacedWords.map { ($0.word, $0.parts) },
    uniquingKeysWith: { _, last in last }
)

/// The entries that divide a name from its generic only where it stands alone.
let spacedNames: Set<String> = Set(spacedWords.filter(\.isName).map(\.word))

/// The longest word in the table, which bounds how far a scan has to look.
let longestSpacedWord: Int = ([0] + spacedWords.map { characterCount($0.word) }).max()!
