// The port of pinyinjs's src/decode/tiao-frames.ts.
//
// `tiáo` adjusts and mixes, and `diào` transfers someone to a post or names a
// key or a tune. The adjusting verb takes a complement saying which way.

/// The complements that say which way something was adjusted: 把音量调低,
/// 把灯调亮. Read as a character, not asked whether it opens a word, since 低
/// stands bare in 调低价格.
private let tiaoWhichWay: Set<String> = [
    "高",
    "低",
    "大",
    "小",
    "快",
    "慢",
    "亮",
    "暗",
    "准",
    "匀",
    "淡",
    "浓",
    "松",
    "紧",
    "强",
    "弱",
]

/// Aspect between a 调 tuning an instrument and its 音: 没调过音了.
private let tiaoAspect: Set<String> = ["过", "過", "了", "好"]

/// What a 调 that is mixing a drink is followed by: 调杯热饮料, 调一杯鸡尾酒.
private let tiaoMixed = ["杯", "一杯", "两杯"]

/// Whether the 调 at a position is adjusting or mixing.
private func isAdjustingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    return tiaoWhichWay.contains(characters[js: at + 1] ?? "")
        || (isBareAt(context, at + 1, tiaoAspect) && characters[js: at + 2] == "音")
        || startsWithAny(context, at + 1, tiaoMixed)
}

/// 调 read `tiáo` where it is adjusting or mixing.
let tiaoFrame = VerbalFrame(
    characters: ["调", "調"],
    reading: syllableOf("tiáo"),
    boundBefore: [],
    boundAfter: [],
    isVerbalAt: isAdjustingAt
)
