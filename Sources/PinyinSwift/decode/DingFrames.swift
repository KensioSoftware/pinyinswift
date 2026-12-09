// The port of pinyinjs's src/decode/ding-frames.ts.
//
// The verb is `dìng` and the noun `dīng`. The verb drives something in and
// says where: 钉进地里, 钉在十字架上.

/// What follows a 钉 that is nailing: where it goes, and aspect.
private let dingComplement: Set<String> = [
    "在",
    "进",
    "入",
    "上",
    "住",
    "牢",
    "死",
    "紧",
    "着",
    "了",
    "到",
]

/// What is nailed, or nailed with: 钉十字架, 钉钉子.
private let dingNailed = ["十字架", "钉子"]

/// The passive marker. Nothing but the verb follows it: 被钉十字架.
private let dingPassive = "被"

/// Whether the 钉 at a position is nailing.
private func isNailingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    isBareAt(context, at + 1, dingComplement)
        || startsWithAny(context, at + 1, dingNailed)
        || wordEndingAt(context, at) == dingPassive
}

/// 钉 read `dìng` where it is nailing. Unihan gives 釘 `dīng` alone, so only
/// 钉 is here.
let dingFrame = VerbalFrame(
    characters: ["钉"],
    reading: syllableOf("dìng"),
    boundBefore: [],
    boundAfter: [],
    isVerbalAt: isNailingAt
)
