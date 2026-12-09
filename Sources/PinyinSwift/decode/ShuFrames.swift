// The port of pinyinjs's src/decode/shu-frames.ts.
//
// The verb is `shǔ` and the noun `shù`. A 数 on its own is most often
// "several" before a number or a measure word, or the tail of a compound the
// dictionary lacks. The verb counts up to something, or takes 了 or 一下.

/// The 到 of 数到十, which only counting is followed by.
private let shuUpTo: Set<String> = ["到"]

/// Aspect after the verb: 我数了一下, 你有试过数星星吗.
private let shuAspect: Set<String> = ["了", "着", "过", "過"]

/// How many times, which only a verb is followed by.
private let shuTimes = ["一下", "一遍", "一数"]

/// What can come straight before a 数 that is counting. 在 is left out, since
/// 在数分钟内 is "within a few minutes".
private let shuBefore: Set<String> = ["开始", "会", "能", "可以", "请", "再", "一起", "帮"]

/// The tags of what a counting 数 can be followed by after `shuBefore`:
/// nouns of every kind and pronouns.
private func isCountedTag(_ tag: String) -> Bool {
    tag.jsHasPrefix("n") || tag == "r"
}

/// The spans of time 数 counts as "several": 数小时, 数日, 数年.
private let shuTime = [
    "小时",
    "年",
    "天",
    "日",
    "月",
    "周",
    "星期",
    "世纪",
    "分钟",
    "秒",
]

/// Whether the 数 at a position is counting.
///
/// A numeral in front of it makes it part of a number, as in 十数人.
private func isCountingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    if quantityCharacters.contains(characters[js: at - 1] ?? "") {
        return false
    }
    if isBareAt(context, at + 1, shuUpTo)
        || startsWithAny(context, at + 1, shuTimes)
        || isBareAt(context, at + 1, shuAspect)
    {
        return true
    }
    guard let before = wordEndingAt(context, at), shuBefore.contains(before) else {
        return false
    }
    if isRunEnd(context, at + 1) {
        return true
    }
    return !startsWithAny(context, at + 1, shuTime)
        && isCountedTag(tagOf(context, wordStartingAt(context, at + 1)))
}

/// The characters before it that bind it into a compound reading it
/// otherwise: 岁数, 多数, 人数, 次数, 分数. 倒数 counts too, so it is left out.
private let shuBoundBefore = charactersOf(
    "岁歲多少人次倍分无無函指常变變参參级級总總页頁字步票件户戶名头頭号號礼禮算整基奇偶正负負复複小半单單双雙实實虚虛质質素回场場"
)

/// The characters after it that bind it into such a compound.
private let shuBoundAfter: Set<String> = []

/// 数 read `shǔ` where it is counting.
let shuFrame = VerbalFrame(
    characters: ["数", "數"],
    reading: syllableOf("shǔ"),
    boundBefore: shuBoundBefore,
    boundAfter: shuBoundAfter,
    isVerbalAt: isCountingAt
)
