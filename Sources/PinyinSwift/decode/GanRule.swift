// The port of pinyinjs's src/decode/gan-rule.ts.

/// 干 read `gān` where it means "to concern".
///
/// The character is stored `gàn` with `gān` as an alternate, so 这不干你的事
/// came out `Zhè bú gàn nǐ de shì`. The full tier holds 不干 as `bù gàn`, which
/// is right for 我不干了, and an edge reading `gàn` across a frame is taken off
/// the lattice with the rest. See ``isConcerningAt(_:_:_:)`` for the frames.
let concerningGan = EdgeRule(name: "concerning-gan") { context in
    let characters = context.characters
    let dictionary = context.dictionary
    let edge = context.edge
    if edge.reading.count != edge.to - edge.from {
        return .keep
    }
    var verdict: EdgeVerdict = .keep
    var at = edge.from
    while at < edge.to {
        defer { at += 1 }
        if !isConcerningAt(dictionary, characters, at) {
            continue
        }
        if !isGan(edge.reading[js: at - edge.from]) {
            return .forbid
        }
        if edge.to - edge.from == 1 {
            verdict = .force
        }
    }
    return verdict
}
