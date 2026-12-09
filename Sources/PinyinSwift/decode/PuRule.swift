// The port of pinyinjs's src/decode/pu-rule.ts.
//
// 上铺 is the upper bunk, a noun, but the same two characters are as often a
// 上 closing a place and the verb that spreads something over it: 地板上铺着地毯.

/// The word in both scripts.
private let puShangPu: Set<String> = ["上铺", "上鋪"]

/// What only the verb 铺 takes: 铺着, 铺满.
private let puSpreading: Set<String> = ["着", "著", "满", "滿"]

/// What follows the verb 铺 and can also follow the bunk: 铺了, 铺好. These
/// settle it only where the 上 closes a noun of place.
private let puCompleting: Set<String> = ["了", "好"]

/// The tags of a word the 上 can close: 床, 地板, 桌子, 身. The regex
/// `/^(?:n|s|f|ng)$/u`.
private let puPlaceTags: Set<String> = ["n", "s", "f", "ng"]

/// 上铺 is taken off the lattice where the 铺 is the verb.
///
/// That is where 着 or 满 follows it, or where 了 or 好 follows it and a noun
/// stands before the 上. This changes the segmentation and the spacing rather
/// than a syllable: `dìbǎn shàng pūzhe`, not `dìbǎn shàngpù zhe`.
let locativeShangPu = EdgeRule(name: "locative-shang-pu") { context in
    let edge = context.edge
    let characters = context.characters
    if !puShangPu.contains(edge.text) {
        return .keep
    }
    let next = characters[js: edge.to] ?? ""
    if puSpreading.contains(next) {
        return .forbid
    }
    let place = wordEndingAt(context, edge.from, 3)
    return puCompleting.contains(next)
        && place != nil
        && puPlaceTags.contains(tagOf(context, place))
        ? .forbid
        : .keep
}

/// The character in both scripts.
private let puPu: Set<String> = ["铺", "鋪"]

/// The aspect particles, which only a verb takes.
private let puAspect: Set<String> = ["着", "著", "了", "过", "過"]

/// The verb's reading.
private let puSpread = syllableOf("pū")

/// A word reading 铺 as anything but `pū` before an aspect particle is taken
/// off the lattice.
///
/// `pù` is the shop and the bed, and a noun takes no 着 or 过. The particle has
/// to follow the 铺 inside the word: 店铺 and 床铺 are nouns whatever comes
/// after them.
let spreadingPu = EdgeRule(name: "spreading-pu") { context in
    let edge = context.edge
    let characters = context.characters
    var at = edge.from
    while at < edge.to - 1 {
        defer { at += 1 }
        let here = edge.reading[js: at - edge.from]
        if puPu.contains(characters[js: at] ?? "")
            && puAspect.contains(characters[js: at + 1] ?? "")
            && here != nil
            && !isSameSyllable(here!, puSpread)
        {
            return .forbid
        }
    }
    return .keep
}
