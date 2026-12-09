// The port of pinyinjs's src/decode/reduplication-rule.ts: how a verb is read
// when it is said twice with 了 or 一 between.

/// What can stand between the halves of a reduplicated verb.
///
/// 看了看 is the completed form and 看一看 the tentative one. A noun or a 量词
/// repeats with 一 as well (一天一天), and ``reduplicatedAt(_:_:)`` turns that
/// shape away by the numeral in front.
private let infix: Set<String> = ["了", "一"]

/// Whether a tagged word of more than one character starts or ends at a
/// position.
private func isInTaggedWord(_ words: [String], _ context: EdgeContext) -> Bool {
    words.contains { word in
        toCharacters(word).count > 1 && tagOf(context, word) != ""
    }
}

/// Where the reduplication covering a position starts, or `nil`.
///
/// The position is either half. A numeral in front makes it a count said
/// twice (一种一种). A tagged word ending at the first half claims that half
/// (多数一数). A tagged word starting at the second half claims that one, which
/// is how 数了数字 keeps 数字 `shùzì`.
private func reduplicatedAt(_ context: EdgeContext, _ at: Int) -> Int? {
    let characters = context.characters
    let character = characters[js: at] ?? ""
    var head: Int?
    if infix.contains(characters[js: at + 1] ?? "") && characters[js: at + 2] == character {
        head = at
    } else if infix.contains(characters[js: at - 1] ?? "")
        && characters[js: at - 2] == character
    {
        head = at - 2
    }
    guard let head else {
        return nil
    }
    if quantityCharacters.contains(characters[js: head - 1] ?? "")
        || isInTaggedWord(wordsEndingAt(context, head + 1), context)
        || isInTaggedWord(wordsStartingAt(context, head + 2), context)
    {
        return nil
    }
    return head
}

/// The syllable a reduplication gives the character at a position, or `nil`
/// where it gives none.
private func verbalSyllableAt(_ context: EdgeContext, _ at: Int) -> Syllable? {
    guard let verbal = verbalReadings[context.characters[js: at] ?? ""] else {
        return nil
    }
    return reduplicatedAt(context, at) == nil ? nil : verbal
}

/// Whether an edge longer than one character reads either half another way.
///
/// 一卷 reaches into the second half of 卷一卷, and the decode read it
/// `juǎn yíjuàn` through that word.
private func readsAgainst(_ context: EdgeContext) -> Bool {
    let edge = context.edge
    if edge.reading.count != edge.to - edge.from {
        return false
    }
    return edge.reading.enumerated().contains { offset, syllable in
        guard let said = verbalSyllableAt(context, edge.from + offset) else {
            return false
        }
        return !isSameSyllable(syllable, said)
    }
}

/// A verb said twice around 了 or 一 takes its verbal reading on both halves.
///
/// 数 is stored `shù`, the noun. 数数 is a word and reads `shǔshù`, but with 了
/// between the halves the word is gone and 他数了数 came out `shù le shù`. The
/// same shape split 弹了弹 into `tán le dàn`. See ``verbalReadings`` for the
/// characters and ``reduplicatedAt(_:_:)`` for the shapes turned away.
let reduplicatedVerb = EdgeRule(
    name: "reduplicated-verb",
    verdictFor: { context in
        let edge = context.edge
        if edge.to - edge.from != 1 {
            return readsAgainst(context) ? .forbid : .keep
        }
        let said = verbalSyllableAt(context, edge.from)
        let here = edge.reading[js: 0]
        guard let said, let here else {
            return .keep
        }
        return isSameSyllable(here, said) ? .force : .keep
    }
)
