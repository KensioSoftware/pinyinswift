// The port of pinyinjs's src/decode/huan-rule.ts.

// Whether a 还 is giving something back or is the adverb. The adverb `hái`
// comes in front of a verb or an adjective. The verb `huán` takes an object,
// most often money, a book or a debt.

/// Whether a syllable is `huán`, the verbal reading of 还.
func isHuan(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .h && syllable?.final == .uan && syllable?.tone == .second
}

/// The character in both scripts.
private let returning: Set<String> = ["还", "還"]

/// What a 还 gives back, in both scripts: money, a book and an account.
///
/// Written out because the tags will not do it: jieba tags 有点, 客气, 问 and
/// 头 `n`, and 还有点, 还客气, 还问 and 还头一回 are all the adverb.
private let returned: Set<String> = ["钱", "錢", "书", "書", "账", "賬", "帳"]

/// Whether the 还 at a position has something given back after it.
///
/// The object has to stand clear of a tagged word of its own. 他还书法很好 has
/// 书法 after the 还, and that 还 is the adverb.
private func isReturningAt(_ context: EdgeContext, _ at: Int) -> Bool {
    if !returned.contains(context.characters[js: at + 1] ?? "") {
        return false
    }
    return !wordsStartingAt(context, at + 1).contains { word in
        toCharacters(word).count > 1 && tagOf(context, word) != ""
    }
}

/// 还 read as `huán` where it gives back money, a book or an account.
///
/// The character is stored `hái` with `huán` as an alternate. 还钱 is a word in
/// the full tier only, so the standard tier read 我得去银行还钱 as `hái qián`.
///
/// An untagged pair ending in 还 is taken off the lattice where it reads the 还
/// `hái`, for the reason ``teachingJiao`` gives. 倒还 is a key the full tier
/// holds with no part of speech.
let returningHuan = EdgeRule(name: "returning-huan") { context in
    let edge = context.edge
    if returning.contains(edge.text) {
        return isHuan(edge.reading[js: 0]) && isReturningAt(context, edge.from)
            ? .force
            : .keep
    }
    return edge.partOfSpeech == ""
        && returning.contains(toCharacters(edge.text).jsAt(-1) ?? "")
        && edge.reading.count == edge.to - edge.from
        && !isHuan(edge.reading.jsAt(-1))
        && isReturningAt(context, edge.to - 1)
        ? .forbid
        : .keep
}
