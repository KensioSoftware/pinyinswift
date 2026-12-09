// The port of pinyinjs's src/decode/liang-frames.ts.
//
// The verb is `liáng` and the noun `liàng`. The verb has someone doing the
// measuring in front of it and the thing measured, or 了 or 一下, after it.

/// What a measuring 量 takes straight after it: aspect. 量过 is left out,
/// because 需求量过大 is "the demand is too great".
private let liangAspect: Set<String> = ["了", "着"]

/// How many times, which only a verb is followed by.
private let liangTimes = ["一下", "一次", "一遍"]

/// What is measured: the body's readings and a thing's dimensions. The word
/// has to stand straight after the 量.
private let liangMeasured = [
    "体温",
    "血压",
    "身高",
    "体重",
    "脉搏",
    "尺寸",
    "长度",
    "宽度",
    "高度",
    "厚度",
    "深度",
    "直径",
    "腰围",
    "胸围",
    "距离",
    "面积",
    "温度",
]

/// What can come straight before a 量 that is measuring. 能 makes a compound
/// with 量, so it is out.
private let liangBefore: Set<String> = [
    "请",
    "帮",
    "给",
    "正在",
    "再",
    "先",
    "要",
    "会",
    "可以",
]

/// The tag prefix jieba gives a noun.
private let liangNounTag = "n"

/// Whether the 量 at a position is measuring.
///
/// Where nothing after it says so, the word in front of it has to, and
/// something measurable has to follow: 正在量病人的脉搏.
private func isMeasuringAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    if isBareAt(context, at + 1, liangAspect)
        || startsWithAny(context, at + 1, liangTimes)
        || startsWithAny(context, at + 1, liangMeasured)
        || characters[js: at + 1] == "量"
        || characters[js: at - 1] == "量"
    {
        return true
    }
    let before = wordEndingAt(context, at)
    return before != nil
        && liangBefore.contains(before!)
        && tagOf(context, wordStartingAt(context, at + 1)).jsHasPrefix(liangNounTag)
}

/// The characters before it that bind it into a compound reading it
/// otherwise: 打量, 商量, 能量, 测量, 考量.
private let liangBoundBefore = charactersOf(
    "打商思估掂酌衡丈测測考能力质質数數重容含流产產销銷雨剂劑胆膽热熱音尽盡大少适適总總增计計度用储儲存变變等限降雪电電光当當"
)

/// The characters after it that bind it into such a compound: 量力, 量产,
/// 量子, 量词.
private let liangBoundAfter = charactersOf("力产產子词詞刑化级級表程变變")

/// 量 read `liáng` where it is measuring.
let liangFrame = VerbalFrame(
    characters: ["量"],
    reading: syllableOf("liáng"),
    boundBefore: liangBoundBefore,
    boundAfter: liangBoundAfter,
    isVerbalAt: isMeasuringAt
)
