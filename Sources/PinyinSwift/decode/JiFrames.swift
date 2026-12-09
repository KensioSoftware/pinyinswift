// The port of pinyinjs's src/decode/ji-frames.ts.
//
// `jì` ties, and `xì` is the noun of 历史系 and 日系 and the literary copula.
// The tying verb takes a complement or aspect, or what is tied.

/// What follows a 系 that is tying: a complement or aspect.
private let jiComplement: Set<String> = [
    "好",
    "上",
    "紧",
    "牢",
    "住",
    "着",
    "著",
    "了",
    "在",
    "得",
]

/// What is tied: 系领带, 系安全带, 系鞋带, 系围裙.
private let jiTied = [
    "领带",
    "鞋带",
    "安全带",
    "围裙",
    "围巾",
    "绳子",
    "带子",
    "丝带",
    "腰带",
    "皮带",
    "头绳",
    "红领巾",
    "蝴蝶结",
]

/// Whether the 系 at a position is tying something.
private func isTyingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    isBareAt(context, at + 1, jiComplement) || startsWithAny(context, at + 1, jiTied)
}

/// The characters before it that bind it into a compound reading it
/// otherwise: 关系, 联系, 体系, 星系.
private let jiBoundBefore = charactersOf(
    "关關联聯连連维維体體派星直世谱譜嫡旁菌根水语語品恒恆阳陽河院"
)

/// The characters after it that bind it into such a compound: 系统, 系列, 系数.
private let jiBoundAfter = charactersOf("统統列数數")

/// 系 read `jì` where it is tying something. Unihan gives 繫 `xì` alone, so
/// only 系 is here.
let jiFrame = VerbalFrame(
    characters: ["系"],
    reading: syllableOf("jì"),
    boundBefore: jiBoundBefore,
    boundAfter: jiBoundAfter,
    isVerbalAt: isTyingAt
)
