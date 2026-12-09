// The port of pinyinjs's src/decode/dongxi-rule.ts.
//
// Whether a 东西 is a thing or the compass directions east and west. The
// dictionary holds 东西 as `dōngxi`, the thing, and descriptions of roads and
// buildings put the directions in front of words it does not join to them:
// 东西走向, 东西向, 东西两侧.

/// The word, in both scripts.
private let dongxi: Set<String> = ["东西", "東西"]

/// Words after 东西 that make it a direction: 东西走向, 东西方向.
private let orientations: Set<String> = ["走向", "方向"]

/// What a 两 after the directions counts: 东西两侧, 东西两端. Listed because
/// 这东西两块钱 is the thing and its price.
private let sides = Set(toCharacters("侧側边邊端岸厢廂翼头頭面半"))

/// The 向 of 东西向的街道.
private let xiang: Set<String> = ["向"]

/// The 两 of 东西两侧.
private let liang: Set<String> = ["两", "兩"]

/// What may follow the 向 of 东西向 for it to be an orientation: 的 or the end
/// of the run. 把东西向他扔过去 is the thing, thrown towards him.
private let afterXiang: Set<String> = ["的", ""]

/// Whether what follows a 东西 ending at a position makes it the directions.
private func isOrientedAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    let next = characters[js: at] ?? ""
    if wordsStartingAt(context, at).contains(where: { word in orientations.contains(word) }) {
        return true
    }
    if liang.contains(next) {
        return sides.contains(characters[js: at + 1] ?? "")
    }
    return xiang.contains(next) && afterXiang.contains(characters[js: at + 1] ?? "")
}

/// 东西 taken apart where it names the directions.
///
/// 这条路是东西走向的 came out `dōngxi zǒuxiàng`. Taking the edge away leaves 东
/// and 西 their own readings, `dōng xī`, written apart.
let compassDongxi = EdgeRule(
    name: "compass-dongxi",
    verdictFor: { context in
        let edge = context.edge
        return dongxi.contains(edge.text) && isOrientedAt(context, edge.to)
            ? .forbid
            : .keep
    }
)
