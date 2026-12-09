// The port of pinyinjs's src/decode/zhao-rule.ts: the reading rule for 着
// where it is the result of a potential complement.

/// The character, in both scripts.
private let zhe: Set<String> = ["着", "著"]

/// What stands between the verb and the 着: 睡不着 and 用得着.
private let markers: Set<String> = ["不", "得"]

/// Verbs that take 不着 and 得着 but that jieba tags as something else.
///
/// 用 is tagged `p`, 够 and 轮 `zg` and 等 `u`, and 用不着, 够不着, 轮不着 and
/// 等不着 are as common as any.
private let untaggedVerbs = Set(toCharacters("用够夠轮輪等"))

/// Whether a syllable is `zháo`, the reading 着 takes as a result.
private func isZhao(_ syllable: Syllable?) -> Bool {
    guard let syllable else {
        return false
    }
    return syllable.initial == .zh && syllable.final == .ao && syllable.tone == .second
}

/// Whether a word can take 着 as its result.
private func isVerb(_ context: EdgeContext, _ word: String?) -> Bool {
    guard let word else {
        return false
    }
    return tagOf(context, word).hasPrefix("v") || untaggedVerbs.contains(word)
}

/// Whether the 着 at a position closes a verb, then 不 or 得.
///
/// The 不 or 得 has to stand alone, which keeps 取得着 and 获得着, where the 着
/// is aspect on a verb ending in 得. The core tier has no words to say so, and
/// `lexicalStems` stands in for them. The 着 has to stand alone too, which
/// keeps 不着急 and 着凉, and no longer word may start at the 不, which keeps
/// 说话不着边际 `bù zhuó`.
private func isResultAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let marker = at - 1
    if !markers.contains(context.characters[js: marker] ?? "")
        || startsLongerWord(context, at)
        || endsLongerWord(context, at)
        || (context.characters[js: marker] == "得"
            && lexicalStems.contains(context.characters[js: marker - 1] ?? ""))
        || wordsStartingAt(context, marker).contains(where: { word in
            toCharacters(word).count > 2
        })
    {
        return false
    }
    return isVerb(context, wordEndingAt(context, marker))
}

/// 着 read `zháo` where it closes a potential complement after a verb.
///
/// 着 is stored `zhe`, the aspect particle, with `zháo`, `zhuó` and `zhāo` as
/// alternates. The full tier holds 不着 as a word read `bù zháo`; the standard
/// and core tiers do not, so 他着急得睡不着 came out `shuì bù zhe` in both.
/// 用得着 has no word in any tier.
let resultativeZhao = EdgeRule(
    name: "resultative-zhao",
    verdictFor: { context in
        let edge = context.edge
        if edge.to - edge.from != 1
            || !zhe.contains(edge.text)
            || !isZhao(edge.reading[js: 0])
        {
            return .keep
        }
        return isResultAt(context, edge.from) ? .force : .keep
    }
)
