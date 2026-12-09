// The port of pinyinjs's src/decode/obtain-rule.ts: the reading rule for 得
// where it means "to obtain": an illness, a score or a prize.

/// Whether a syllable is `dé`, the reading 得 takes as a verb of its own.
private func isDe(_ syllable: Syllable?) -> Bool {
    guard let syllable else {
        return false
    }
    return syllable.initial == .d && syllable.final == .e && syllable.tone == .second
}

/// Whether a syllable is `le`, the aspect reading of 了.
private func isLe(_ syllable: Syllable?) -> Bool {
    guard let syllable else {
        return false
    }
    return syllable.initial == .l && syllable.final == .e && syllable.tone == .neutral
}

/// What the rule says about the character of an edge at one position.
///
/// Only edges starting at the 得 or the 了 are judged. A word ending in the 得,
/// such as 获得, already reads it `dé` or is no business of this rule.
private func verdictAt(_ context: EdgeContext, _ at: Int) -> EdgeVerdict {
    let edge = context.edge
    if obtainsAt(context, at) {
        return edge.from == at && !isDe(edge.reading[js: 0]) ? .forbid : .keep
    }
    if obtainsAt(context, at - 1) {
        return edge.from == at && !isLe(edge.reading[js: 0]) ? .forbid : .keep
    }
    return .keep
}

/// 得了 read `dé le` in front of an illness, a score or a prize, as in
/// 他得了感冒 and 他得了几分.
///
/// 得 is stored as the particle `de`, so a bare 得 came out `de` here too.
/// After a verb `potentialLiao` took the 得 for the marker of a potential
/// complement. That rule steps aside for the same frame, and this one takes
/// the particle and `liǎo` off the lattice.
let obtainingDe = EdgeRule(
    name: "obtaining-de",
    verdictFor: { context in
        let edge = context.edge
        if edge.reading.count != edge.to - edge.from {
            return .keep
        }
        var at = edge.from
        while at < edge.to {
            if verdictAt(context, at) == .forbid {
                return .forbid
            }
            at += 1
        }
        return .keep
    }
)
