// The port of pinyinjs's src/decode/dou-rule.ts.
//
// The 都 that is the adverb *all*, read into a place name in front of it. 花都
// is a district of Guangzhou, held as a proper noun, but in running text it is
// nearly always 花 *flowers* and 都 *all*: 花都开了.

/// The place names whose first character is a common noun that 都 can sum up.
private let names: Set<String> = ["花都"]

/// The tag prefix jieba gives a noun.
private let nounTag = "n"

/// 花都 is taken apart where no noun follows it.
///
/// The district names what it holds (花都区, 花都机场). Where a verb, an adverb,
/// a 是 or the end of the run follows, the 都 is the adverb, and taking the
/// edge away leaves 花 and 都 to read `huā dōu`.
let summingDou = EdgeRule(
    name: "summing-dou",
    verdictFor: { context in
        let edge = context.edge
        return names.contains(edge.text)
            && !tagOf(context, wordStartingAt(context, edge.to)).jsHasPrefix(nounTag)
            ? .forbid
            : .keep
    }
)
