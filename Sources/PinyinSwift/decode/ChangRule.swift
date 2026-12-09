// The port of pinyinjs's src/decode/chang-rule.ts.
//
// Whether a 长 is a length or a growing. What decides it is the words on
// either side, and each shape here names one side of that context and checks
// the other.

/// Whether a syllable is `cháng`, the stative reading of 长.
private func isChang(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .ch
        && syllable?.final == .ang
        && syllable?.tone == .second
}

/// Adverbs that measure a quality rather than modify an action.
///
/// Written out rather than taken from a tag, since jieba's tags name the wrong
/// set in both directions (很 is `zg`, 多 is `m`, and 已经 and 就 are `d`). 还 and
/// 不 are absent because they modify verbs as readily as qualities. Matched
/// against every word ending in front of the 长, since 得很 hides its 很.
private let degree: Set<String> = [
    "一样",
    "十分",
    "多",
    "多么",
    "好",
    "如此",
    "尽量",
    "很",
    "格外",
    "极",
    "极其",
    "比较",
    "略",
    "相当",
    "真",
    "稍",
    "稍微",
    "越",
    "越来越",
    "这么",
    "这样",
    "那么",
    "那样",
    "更",
    "最",
    "有多",
    "特别",
    "老",
    "够",
    "挺",
    "太",
    "非常",
]

/// What shows a 长 to be growing even with a degree word in front of it: 得
/// (越长得快), 着 (长着) and 越 (越长越高).
///
/// 了 and 的 are not here: after an adverb and a 长 they are the sentence
/// particle and the attributive (时间太长了, 很长的道路).
private let growing: Set<String> = ["得", "着", "越"]

/// What growing produces, as the far half of 越长越X: 越长越高, 越长越胖.
private let grownInto: Set<String> = ["高", "大", "胖", "壮", "结实"]

/// Whether an edge is the 越长 of a 越长越X saying something grew.
///
/// 越长 is an untagged key read `yuè cháng`, the only one of its shape, from
/// `large_pinyin.txt` alone. Forbidding it leaves the character's default,
/// `zhǎng`, with `cháng` still standing as a rival, since 越长越X is genuinely
/// ambiguous.
private func isGrowthCorrelative(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    return edge.text == "越长"
        && edge.partOfSpeech == ""
        && characters[js: edge.to] == "越"
        && grownInto.contains(characters[js: edge.to + 1] ?? "")
}

/// 长 read as `cháng` where its context makes it the adjective.
///
/// The character is stored `zhǎng` with `cháng` as an alternate, and that
/// default reads titles such as 署长 and 团长 correctly, so this forces the
/// adjective only where a context settles it: a degree adverb in front, a
/// comparison, intensifier or measurement after (chang-complement), a
/// predicative or attributive frame (chang-context), or a span of time
/// (chang-span). A verb in front is not one of the contexts. The 越长越X shape
/// is pushed the other way.
let adjectivalChang = EdgeRule(
    name: "adjectival-chang",
    verdictFor: { context in
        let characters = context.characters
        let edge = context.edge
        if isGrowthCorrelative(context) {
            return .forbid
        }
        if edge.text != "长" || !isChang(edge.reading[js: 0]) {
            return .keep
        }
        if growing.contains(characters[js: edge.to] ?? "") {
            return .keep
        }
        if isPredicated(context)
            || isAttributive(context)
            || isSpanAhead(context)
            || isCoordinated(context)
            || isBecome(context)
            || isSpanMeasured(context)
            || isComparedWith(context)
            || isCompared(context)
            || isMeasured(context)
        {
            return .force
        }
        return wordsEndingAt(context, edge.from).contains { degree.contains($0) }
            ? .force
            : .keep
    }
)
