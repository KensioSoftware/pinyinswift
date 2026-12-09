// The port of pinyinjs's src/decode/zhi-frames.ts: whether a 只 is counting
// something or is the adverb "only".
//
// The measure word is `zhī` and the adverb is `zhǐ`. 繁體 writes the measure
// word 隻, so a 只 is ambiguous in 简体 text only.

/// The character this rule reads.
private let zhi = "只"

/// Whether a syllable is `zhī`, the measure word.
func isZhi(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .zh && syllable?.final == .i && syllable?.tone == .first
}

/// What can count a 只 besides the numerals themselves.
///
/// 几 asks how many and 半 is half of one (半只烧鸡). 每 is "each", which is
/// always followed by a measure word.
private let counting: Set<String> = quantityCharacters.union(["几", "幾", "半", "每"])

/// What can stand between a number and its measure word to make it
/// approximate, as in 十多只, 百余只 and 十来只.
private let approximate: Set<String> = ["多", "余", "餘", "来", "來"]

/// The demonstratives a measure word follows.
///
/// 這 is in for mixed text such as 總算把那只野貓趕跑了.
private let demonstratives: Set<String> = ["这", "這", "那", "哪"]

/// The tags of a word a demonstrative's 只 can count.
///
/// Nouns of every kind, adjectives (那只黑鸟), untagged keys, and `zg`, which
/// jieba gives 鸟. A verb, an adverb, a preposition or a conjunction after 这只
/// makes the 只 the adverb (这只会导致无休止的争论).
private func isCountedTag(_ tag: String) -> Bool {
    tag == "" || tag == "zg" || tag == "a" || tag.jsHasPrefix("n")
}

/// Whether a tagged word of more than one character ends at a position.
///
/// Untagged keys such as the full tier's 的那 are left out, since 屋顶上的那只猫
/// is 的 and then 那.
private func endsTaggedWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsEndingAt(context, at).contains { word in
        toCharacters(word).count > 1 && tagOf(context, word) != ""
    }
}

/// The ordinal mark, which leaves the number after it counting (第三只猫).
private let zhiOrdinal = "第"

/// Where the number in front of a position starts, or `nil` where no number
/// ends there.
///
/// 多少 is a number of its own. 多, 余 and 来 count only after a numeral, which
/// keeps 最多只能 out. A lone 半 after another numeral is 一半, which is half of
/// something rather than half of one, so 一半只是 is out too.
private func numberStartBefore(_ characters: [String], _ at: Int) -> Int? {
    if characters[js: at - 2] == "多" && characters[js: at - 1] == "少" {
        return at - 2
    }
    var end = at
    if approximate.contains(characters[js: end - 1] ?? "")
        && counting.contains(characters[js: end - 2] ?? "")
    {
        end -= 1
    }
    if characters[js: end - 1] == "半" && counting.contains(characters[js: end - 2] ?? "") {
        return nil
    }
    var from = end
    while from > 0 && counting.contains(characters[js: from - 1] ?? "") {
        from -= 1
    }
    return from == end ? nil : from
}

/// Whether the number in front of the 只 at a position is counting it.
///
/// A numeral inside a longer word belongs to that word: 唯一只有 has 唯一 ending
/// at the 只. An ordinal is the one longer word allowed, since 第三 still
/// counts.
private func isNumberedAt(_ context: EdgeContext, _ at: Int) -> Bool {
    guard let from = numberStartBefore(context.characters, at) else {
        return false
    }
    let before = wordEndingAt(context, at)
    let held = before.map { at - toCharacters($0).count } ?? at
    return held >= from || (held == from - 1 && context.characters[js: held] == zhiOrdinal)
}

/// Whether the 只 at a position is a demonstrative's measure word.
///
/// No tagged word may end at the 只 and take the demonstrative with it, which
/// keeps 刹那 and 支那 out. A longer word starting at the 只 and reading it
/// other than `zhī` makes it the adverb (这只是, 那只有). See
/// ``isCountedTag(_:)`` for what has to follow.
private func isDemonstratedAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let before = context.characters[js: at - 1] ?? ""
    if !demonstratives.contains(before) || endsTaggedWord(context, at) {
        return false
    }
    let adverbial = wordsStartingAt(context, at).contains { word in
        toCharacters(word).count > 1
            && !isZhi(context.dictionary.lookup(word)?.reading[js: 0])
    }
    if adverbial {
        return false
    }
    guard let counted = wordStartingAt(context, at + 1) else {
        return true
    }
    return isCountedTag(tagOf(context, counted))
}

/// Whether the 只 at a position is a measure word.
func isMeasureAt(_ context: EdgeContext, _ at: Int) -> Bool {
    context.characters[js: at] == zhi
        && (isNumberedAt(context, at) || isDemonstratedAt(context, at))
}
