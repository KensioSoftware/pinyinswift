// The port of pinyinjs's src/decode/dry-gan-rule.ts.

/// 干 read `gān` where it means "dry".
///
/// The character is stored `gàn` with `gān` as an alternate, so 西北的冬天又干
/// 又冷 came out `yòu gàn yòu lěng` and was written 又幹又冷 in 繁體. See
/// ``isDryAt(_:_:_:)`` for the frames.
///
/// The 繁體 follows the reading: a lone 干 read `gān` is written 乾 unless it
/// means "to concern", which the frames here never match.
let dryGan = EdgeRule(name: "dry-gan") { context in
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
        if !isDryAt(dictionary, characters, at) {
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
