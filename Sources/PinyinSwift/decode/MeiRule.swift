// The port of pinyinjs's src/decode/mei-rule.ts: the 美的 that is an
// adjective and its 的, and not the brand.
//
// 美的 is a word, the name of the appliance maker read `Měidí`, and the
// dictionary holds it as a proper noun. The same two characters are far more
// often 美 "beautiful" and the particle after it: 最美的姑娘, 很美的动物.

/// The word, in both scripts.
private let brand: Set<String> = ["美的"]

/// The words that grade or assert an adjective, in both scripts.
///
/// Each one says something about how beautiful a thing is, and a company name
/// takes none of them. 多 is in for 多美的日出啊, the exclamation.
private let degree: Set<String> = [
    "最",
    "很",
    "更",
    "太",
    "真",
    "挺",
    "多",
    "多么",
    "多麼",
    "非常",
    "十分",
    "特别",
    "特別",
    "极其",
    "極其",
    "比较",
    "比較",
    "相当",
    "相當",
    "如此",
    "这么",
    "這麼",
    "那么",
    "那麼",
    "这样",
    "這樣",
    "那样",
    "那樣",
]

/// The copula, which asserts 美 of its subject (都是美的) and also names what a
/// thing is (这是美的冰箱, a Midea fridge).
private let copula = "是"

/// The tag prefix jieba gives a noun.
private let nounTag = "n"

/// Whether the 美的 starting at a position is graded or asserted.
///
/// A degree word in front always grades it. A 是 asserts it only where nothing
/// follows for 美的 to name: 都是美的 is beautiful, and 这是美的冰箱 is the
/// brand.
private func isGraded(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    let before = wordsEndingAt(context, from, 2)
    if before.contains(where: { word in degree.contains(word) }) {
        return true
    }
    return before.contains(copula)
        && !tagOf(context, wordStartingAt(context, to)).hasPrefix(nounTag)
}

/// 美的 is taken apart where a degree word or a 是 grades it.
///
/// Taking the edge away leaves 美 and 的 to read as themselves, `měi de`, which
/// is the reading as well as the spacing: the name's 的 is `dí`.
let adjectivalMei = EdgeRule(
    name: "adjectival-mei",
    verdictFor: { context in
        let edge = context.edge
        return brand.contains(edge.text) && isGraded(context, edge.from, edge.to)
            ? .forbid
            : .keep
    }
)
