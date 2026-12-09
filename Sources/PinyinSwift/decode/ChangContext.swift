// The port of pinyinjs's src/decode/chang-context.ts.
//
// The two 长 contexts a degree adverb does not cover. Each names a near side
// that a verb 长 shares, so each has to check the far side as well.

/// The adverbs the degree set leaves out, because they scope a verb just as
/// well: 那座桥不长 against 胡子不长在前额上.
private let scoping: Set<String> = ["不", "还", "還", "又", "已经", "已經"]

/// What may stand between a predicative 长 and the end of its clause: only the
/// particles that close one.
private let closing: Set<String> = ["了", "的", "呢", "吗", "嗎", "啊", "呀"]

/// Whether a 长 is the whole of what an adverb is scoping.
///
/// 那座桥不长, 生得又瘦又长, 距离还长. The adverb is the near side and the end of
/// the clause is the far side, and it takes both.
func isPredicated(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    if !scoping.contains(characters[js: edge.from - 1] ?? "") {
        return false
    }
    return closesClause(context)
}

/// Whether a 长 ends its clause, with at most a closing particle after it.
func closesClause(_ context: EdgeContext) -> Bool {
    guard let after = context.characters[js: context.edge.to] else {
        return true
    }
    return closing.contains(after)
}

/// The tag jieba gives a 量词.
private let measure = "q"

/// The tag prefix a noun carries, which is what an attributive 长 modifies.
private let nounTag = "n"

/// The particle that hands a noun phrase its modifier: 宽松的长外套.
private let possessive = "的"

/// The mark that makes the number after it a position rather than a count.
///
/// Named `changOrdinal` because numeral-shapes exports `ORDINAL`.
private let changOrdinal = "第"

/// Whether the 量词 in front of a position is counting an ordinal.
///
/// 一个长头发的女生 has its subject spoken for by the 一个, and 第一次长胡子 does
/// not. The walk back over the quantity characters is the same one
/// reading-rules' `COUNTED_MEASURE` makes.
private func isOrdinalPhrase(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    var from = at - 1
    while from > 0 && quantityCharacters.contains(characters[js: from - 1] ?? "") {
        from -= 1
    }
    return characters[js: from - 1] == changOrdinal
}

/// Whether a 长 is an adjective in front of the noun it modifies.
///
/// 长头发, 长耳朵. The noun after it says nothing on its own (长毛 and 长知识 are
/// a verb and its object), so the near side has to say the rest: a 量词, 有 or
/// 的 in front leaves it nothing to be the verb of. A verb in front is not
/// enough. Every word ending at the position is asked rather than the longest,
/// because the longest is 一个 where the 量词 is the 个 inside it.
func isAttributive(_ context: EdgeContext) -> Bool {
    let edge = context.edge
    if !tagOf(context, wordStartingAt(context, edge.to)).jsHasPrefix(nounTag) {
        return false
    }
    if isOrdinalPhrase(context, edge.from) {
        return false
    }
    return wordsEndingAt(context, edge.from).contains { word in
        word == "有" || word == possessive || tagOf(context, word) == measure
    }
}
