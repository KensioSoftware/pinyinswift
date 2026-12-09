// The port of pinyinjs's src/decode/chong-frames.ts.
//
// `chōng` rushes, rinses and charges. `chòng` is strong, of a smell or a
// manner, after a degree adverb, and is the preposition of 冲着.

/// The degree adverbs an adjective follows.
private let chongDegree: Set<String> = [
    "很",
    "太",
    "真",
    "挺",
    "好",
    "特别",
    "非常",
    "有点",
    "有点儿",
    "那么",
    "这么",
    "十分",
    "比较",
    "更",
    "最",
]

/// What can close a clause after an adjective: aspect, 的 and the sentence
/// particles.
private let chongClosing: Set<String> = ["了", "的", "啊", "呀", "吧", "呢", "哦"]

/// The 着 of 冲着, in both scripts.
private let chongZhe: Set<String> = ["着", "著"]

/// What stands in front of a 冲 that is rushing in a direction: 往前冲着.
private let chongHeading: Set<String> = ["往", "向", "朝", "前", "外", "里", "裡", "上", "下"]

/// Whether the 冲 at a position opens 冲着 with something after it.
///
/// A 冲着 that closes the clause or follows a direction is still rushing.
private func isFacingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    chongZhe.contains(context.characters[js: at + 1] ?? "")
        && !chongHeading.contains(context.characters[js: at - 1] ?? "")
        && !isRunEnd(context, at + 2)
        && !chongClosing.contains(context.characters[js: at + 2] ?? "")
}

/// Whether the 冲 at a position is strong: after a degree adverb, where the
/// clause ends with it.
private func isStrongAt(_ context: EdgeContext, _ at: Int) -> Bool {
    chongDegree.contains(wordEndingAt(context, at) ?? "")
        && (isRunEnd(context, at + 1) || isBareAt(context, at + 1, chongClosing))
}

/// Whether the 冲 at a position reads `chòng`.
private func isChongAt(_ context: EdgeContext, _ at: Int) -> Bool {
    isStrongAt(context, at) || isFacingAt(context, at)
}

/// 冲 read `chòng` where it is strong, or faces someone as 冲着.
let chongFrame = VerbalFrame(
    characters: ["冲", "衝"],
    reading: syllableOf("chòng"),
    boundBefore: [],
    boundAfter: [],
    isVerbalAt: isChongAt
)
