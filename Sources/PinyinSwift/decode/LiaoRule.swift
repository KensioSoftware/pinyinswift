// The port of pinyinjs's src/decode/liao-rule.ts: the reading rule for 了
// where it closes a potential complement.

/// Whether a syllable is `liǎo`, the complement "able to finish".
private func isLiao(_ syllable: Syllable?) -> Bool {
    guard let syllable else {
        return false
    }
    return syllable.initial == .l && syllable.final == .iao && syllable.tone == .third
}

/// Whether a syllable is the neutral `de` of the structural particle.
private func isParticleDe(_ syllable: Syllable?) -> Bool {
    guard let syllable else {
        return false
    }
    return syllable.initial == .d && syllable.final == .e && syllable.tone == .neutral
}

/// The verdict for an edge covering the 了 of a potential complement.
///
/// The 了 is a word of its own, so 了了 and 得了 are taken apart and only the
/// single `liǎo` is left. A word holding the whole complement, such as 受得了,
/// keeps its place where it reads the 了 `liǎo`.
private func verdictForComplement(_ context: EdgeContext, _ at: Int) -> EdgeVerdict {
    let edge = context.edge
    if !isLiao(edge.reading[js: at - edge.from]) {
        return .forbid
    }
    if edge.from == at {
        return edge.to - edge.from == 1 ? .force : .forbid
    }
    return .keep
}

/// The verdict for an edge covering the 得 in front of that 了.
///
/// The 得 is the particle. 来得 is taken apart so that 来得了 reads like 吃得了,
/// `lái de liǎo`.
private func verdictForMarker(_ context: EdgeContext, _ at: Int) -> EdgeVerdict {
    let edge = context.edge
    if !isParticleDe(edge.reading[js: at - edge.from]) {
        return .forbid
    }
    return edge.to == at + 1 && edge.from < at ? .forbid : .keep
}

/// What the rule says about the character of an edge at one position.
private func verdictAt(_ context: EdgeContext, _ at: Int) -> EdgeVerdict {
    if isPotentialAt(context, at) {
        return verdictForComplement(context, at)
    }
    return isPotentialAt(context, at + 1)
        ? verdictForMarker(context, at)
        : .keep
}

/// 了 read `liǎo` where it closes a potential complement after a verb.
///
/// 了 is stored `le` with `liǎo` and `liào` as alternates. 吃不了 reads `liǎo`
/// through 不了, a dictionary word, but 吃得了 has no word to go through, so
/// 你吃得了吗 came out `nǐ chī de le ma`. 得了 is a word too, `dé le`, and that
/// is the reading 得了吧 and 他得了病 need.
let potentialLiao = EdgeRule(
    name: "potential-liao",
    verdictFor: { context in
        let edge = context.edge
        if edge.reading.count != edge.to - edge.from {
            return .keep
        }
        var verdict: EdgeVerdict = .keep
        var at = edge.from
        while at < edge.to {
            let settled = verdictAt(context, at)
            if settled == .forbid {
                return .forbid
            }
            if settled == .force {
                verdict = .force
            }
            at += 1
        }
        return verdict
    }
)
