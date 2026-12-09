// The port of pinyinjs's src/decode/zhi-rule.ts: the reading rule for 只 where
// it is a measure word.

/// 只 read `zhī` where a number or a demonstrative counts it.
///
/// The character is stored `zhǐ` with `zhī` as an alternate, so 三只猫 came out
/// `sān zhǐ māo`. After a number the measure word is the reading whatever
/// follows, so in 另外两只是母的 the 只是 edge is taken off the lattice, along
/// with any other edge reading the 只 `zhǐ`. After 这, 那 and 哪 the rule waits
/// for a noun or an adjective (see `isDemonstratedAt` in ZhiFrames.swift).
let countingZhi = EdgeRule(
    name: "counting-zhi",
    verdictFor: { context in
        let edge = context.edge
        if edge.reading.count != edge.to - edge.from {
            return .keep
        }
        var verdict: EdgeVerdict = .keep
        var at = edge.from
        while at < edge.to {
            defer { at += 1 }
            if !isMeasureAt(context, at) {
                continue
            }
            if !isZhi(edge.reading[js: at - edge.from]) {
                return .forbid
            }
            if edge.to - edge.from == 1 {
                verdict = .force
            }
        }
        return verdict
    }
)
