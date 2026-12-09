// The port of pinyinjs's src/decode/hang-rule.ts.
//
// The dictionary holds 一行 as `yī xíng`, a party travelling together. After a
// demonstrative or a verb working at it (这一行, 干一行), it is a trade or a
// line, read `háng`.

/// The 行, the same in both scripts.
private let hangHang = "行"

/// The 一 in front of it.
private let hangOne = "一"

/// The reading of 行 as a line or a trade.
private let hangLine: Syllable = syllableOf("háng")

/// What stands before 一行 when it is a trade or a line: 这一行, 干一行.
private let hangBefore: Set<String> = ["这", "這", "那", "哪", "干", "幹", "做", "爱", "愛"]

/// What after 一行 makes it a party again: 这一行人 and 那一行三人.
private let hangParty: Set<String> = Set(
    toCharacters("人们們两兩二三四五六七八九十几幾数數0123456789")
)

/// Whether the 行 at a position is a trade or a line. 这一行程 opens the word
/// 行程 and is left alone.
private func isTradeAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    return characters[js: at] == hangHang
        && characters[js: at - 1] == hangOne
        && hangBefore.contains(characters[js: at - 2] ?? "")
        && !hangParty.contains(characters[js: at + 1] ?? "")
        && !opensTaggedWord(context, at)
}

/// 行 read `háng` in 这一行 and 干一行.
///
/// Where the frame holds, an edge reading the 行 any other way is forbidden,
/// which takes the word 一行 away, and the 行 alone is forced to `háng`.
let tradeHang = EdgeRule(name: "trade-hang") { context in
    let edge = context.edge
    if edge.reading.count != edge.to - edge.from {
        return .keep
    }
    var verdict: EdgeVerdict = .keep
    var at = edge.from
    while at < edge.to {
        defer { at += 1 }
        if !isTradeAt(context, at) {
            continue
        }
        guard let here = edge.reading[js: at - edge.from] else {
            continue
        }
        if !isSameSyllable(here, hangLine) {
            return .forbid
        }
        if edge.to - edge.from == 1 {
            verdict = .force
        }
    }
    return verdict
}
