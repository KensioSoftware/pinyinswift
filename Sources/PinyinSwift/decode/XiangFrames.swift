// The port of pinyinjs's src/decode/xiang-frames.ts.
//
// 照相 is `zhàoxiàng` and a word. Taken apart, as in 照了一张相, the 相 stands
// on its own and would take the commoner `xiāng` of 相信 and 互相.

/// The verb of the photograph, in both scripts.
private let xiangTaking = "照"

/// What can stand between 照 and its 相: aspect, a count and 的.
private let xiangBetween: Set<String> = Set([
    "了",
    "过",
    "過",
    "的",
    "张",
    "張",
    "个",
    "個",
    "几",
    "幾",
]).union(quantityCharacters)

/// How far back the 照 may be.
private let xiangReach = 4

/// Whether the 相 at a position is the photograph of a 照 before it.
///
/// A word ending at the 照 takes it away from the 相, which keeps 按照 and 护照
/// out.
private func isPhotographAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    var back = at - 1
    while back >= max(0, at - xiangReach) {
        defer { back -= 1 }
        let character = characters[js: back] ?? ""
        if character == xiangTaking {
            return !closesTaggedWord(context, back + 1)
        }
        if !xiangBetween.contains(character) {
            return false
        }
    }
    return false
}

/// 相 read `xiàng` where it is a photograph taken.
let xiangFrame = VerbalFrame(
    characters: ["相"],
    reading: syllableOf("xiàng"),
    boundBefore: [],
    boundAfter: [],
    isVerbalAt: isPhotographAt
)
