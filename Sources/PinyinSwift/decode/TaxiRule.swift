// The port of pinyinjs's src/decode/taxi-rule.ts: the taxi 的, which is `dī`
// and a word of its own rather than the particle.
//
// 的士, 的哥, 的姐, 打的, 面的 and 摩的 are six keys spelling the same characters
// as a modifier, a particle 的 and a head.

/// Whether a syllable is `dī`, the reading 的 takes in the taxi vocabulary.
private func isDi(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .d && syllable?.final == .i && syllable?.tone == .first
}

/// The tag prefixes of what can follow a 的 that is the structural particle.
///
/// A noun or a pronoun is the head the particle marks (打的电话). An adjective
/// or an adverb is the complement, where the 的 stands for a 得 (打的很好). None
/// of the four can follow a taxi word. pinyinjs tests the tag against
/// `/^(?:n|r|a|d)/u`.
private let afterParticle = ["n", "r", "a", "d"]

/// Whether a tag is one that can follow the structural particle.
private func followsParticle(_ tag: String) -> Bool {
    afterParticle.contains { tag.jsHasPrefix($0) }
}

/// Where the taxi 的 sits in an edge, or `nil` for every other edge.
private func taxiIn(_ edge: LatticeEdge) -> Int? {
    if edge.to - edge.from != 2 || edge.reading.count != 2 {
        return nil
    }
    if edge.text.jsHasPrefix("的") && isDi(edge.reading[js: 0]) {
        return edge.from
    }
    return edge.text.jsHasSuffix("的") && isDi(edge.reading[js: 1])
        ? edge.from + 1
        : nil
}

/// Whether the taxi key running from a position holds the 的 inside it.
///
/// See ``taxiDi`` for what the two branches are asking.
private func holdsTaxi(_ context: EdgeContext, _ from: Int, _ di: Int) -> Bool {
    if di == from {
        return !startsLongerWord(context, di + 1)
    }
    return !endsLongerWord(context, di)
        && !wordsStartingAt(context, di + 1).contains { word in
            followsParticle(tagOf(context, word))
        }
}

/// Whether a standing taxi key covers the 的 at a position.
///
/// Both keys are asked about, since the 的 can be either character of one: the
/// 的 of 打的士 opens 的士 and closes 打的.
private func isUnderTaxi(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    let dictionary = context.dictionary
    for from in [at - 1, at] {
        let key = from < 0 ? "" : characters.jsSlice(from, from + 2).joined()
        guard let reading = dictionary.lookup(key)?.reading else {
            continue
        }
        if reading.count == 2
            && isDi(reading[js: at - from])
            && holdsTaxi(context, from, at)
        {
            return true
        }
    }
    return false
}

/// 的 read `dī` where the taxi word holding it stands, and written whole there.
///
/// What decides it is what follows the 的. A key beginning with the 的 offers
/// its own second character as the head, and a longer word starting there is
/// the better claim on it (哥哥 in 我的哥哥们). A key ending with the 的 puts the
/// head outside itself, and a word the particle could mark after it, or a
/// longer word ending at the 的 (上面的), undoes the key.
///
/// Where the word stands the bare 的 is taken out from under it, since forcing
/// an edge only settles the rivals covering the same characters, and 的 is cheap
/// enough that a split beat 的士.
let taxiDi = EdgeRule(
    name: "taxi-di",
    verdictFor: { context in
        let edge = context.edge
        if edge.text == "的" {
            return isUnderTaxi(context, edge.from) ? .forbid : .keep
        }
        guard let di = taxiIn(edge) else {
            return .keep
        }
        return !holdsTaxi(context, edge.from, di) ? .forbid : .keep
    }
)
