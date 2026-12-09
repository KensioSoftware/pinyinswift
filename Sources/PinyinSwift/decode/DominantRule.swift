// The port of pinyinjs's src/decode/dominant-rule.ts.
//
// Whether a pair nobody counted may read a function word its rare way. The
// reading decode prices a word by the edge, so a pair the dictionary holds
// beats the same two characters read apart whatever the pair says about them.

/// The highest frequency bucket a word nobody counted lands in.
///
/// A key jieba never listed has a count of zero and lands in bucket 0. A key
/// jieba lists without counting carries its default of 3, and bucket 2 runs
/// from 3 to 8.
private let uncountedBucket = 2

/// What an edge in `uncountedBucket` costs. Rarer edges cost more.
private let uncountedCost = costOfBucket(uncountedBucket)

/// Whether two syllables are the same reading, tone and all.
private func isSame(_ left: Syllable, _ right: Syllable?) -> Bool {
    guard let right else {
        return false
    }
    return left.initial == right.initial
        && left.final == right.final
        && left.tone == right.tone
}

/// The tag prefix jieba gives a noun.
private let nounTag = "n"

/// Whether a pair ending in 都 is a capital's name where it stands.
///
/// A name ends the run (大家习惯把上海称为魔都) or stands in front of a noun
/// (金中都故城). The adverb has a predicate after it (书架上都是书).
private func isCapital(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    return edge.to == characters.count
        || tagOf(context, wordStartingAt(context, edge.to)).jsHasPrefix(nounTag)
}

/// The tag prefix jieba gives a verb.
private let verbTag = "v"

/// Whether a pair opening with 更 is a compound of its own.
///
/// 更 the adverb raises what follows it (会更香, 更适用). 更 the verb *to change*
/// makes compounds with a bare verb beside it (更变). A verb opening a longer
/// word (适用) belongs to that word, and the 更 in front of it is the adverb.
private func isGengCompound(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    let second = edge.from + 1
    return tagOf(context, characters[js: second]).jsHasPrefix(verbTag)
        && !startsLongerWord(context, second)
}

/// Whether a pair reads a function word its rare way on the word's own side.
private func readsRarely(_ context: EdgeContext, _ characters: [String]) -> Bool {
    characters.enumerated().contains { index, character in
        guard let rare = rareReadings[character], isOnSide(rare.side, index) else {
            return false
        }
        if (character == "都" && isCapital(context))
            || (character == "更" && isGengCompound(context))
        {
            return false
        }
        return rare.readings.contains { reading in
            isSame(reading, context.edge.reading[js: index])
        }
    }
}

/// A pair nobody counted that reads a function word its rare way is taken off
/// the lattice.
///
/// 破的 (CC-CEDICT's *to hit the target*) read 气球胀得太大，会破的 as
/// `huì pò dì`, and 更香, 家给, 赚得, 上都 and 中都 did the same to their 更, 给,
/// 赚 and 都. Taking the edge away leaves each character to its usual reading.
/// A counted word keeps its reading (目的, 首都), and so does a pair of more
/// than two characters.
let dominantReading = EdgeRule(
    name: "dominant-reading",
    verdictFor: { context in
        let edge = context.edge
        let characters = toCharacters(edge.text)
        if characters.count != 2
            || edge.reading.count != characters.count
            || edge.cost < uncountedCost
        {
            return .keep
        }
        return readsRarely(context, characters) ? .forbid : .keep
    }
)
