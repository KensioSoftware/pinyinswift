// The port of pinyinjs's src/transcription/bopomofo-tables.ts.

/// The medial (介音) of a syllable, or `.none` for one with none.
enum BopomofoMedial: String, Hashable, Sendable {
    case none = ""
    case i
    case u
    case ü
}

/// The rhyme a syllable ends on, or `.none` where the medial is the whole of
/// the final (於 yú is ㄩ and nothing more).
enum BopomofoRhyme: String, Hashable, Sendable {
    case none = ""
    case a, o, e, ê, ai, ei, ao, ou, an, en, ang, eng, er, m, n, ng
}

/// The symbol each initial is written with. The empty initial has no entry.
let bopomofoInitialSymbols: [Initial: String] = [
    .b: "ㄅ", .p: "ㄆ", .m: "ㄇ", .f: "ㄈ", .d: "ㄉ", .t: "ㄊ", .n: "ㄋ", .l: "ㄌ",
    .g: "ㄍ", .k: "ㄎ", .h: "ㄏ", .j: "ㄐ", .q: "ㄑ", .x: "ㄒ",
    .zh: "ㄓ", .ch: "ㄔ", .sh: "ㄕ", .r: "ㄖ", .z: "ㄗ", .c: "ㄘ", .s: "ㄙ",
]

/// The symbol each medial is written with.
let bopomofoMedialSymbols: [BopomofoMedial: String] = [.i: "ㄧ", .u: "ㄨ", .ü: "ㄩ"]

/// The symbol each rhyme is written with.
///
/// ㄦ is a rhyme of its own and also the 儿化 suffix. ㄇ and ㄋ are initial
/// letters doing rhyme duty for 呣 and 嗯. ㄫ is the obsolete letter for a
/// syllabic ng, so that 嗯 ǹg and 鞥 ēng come out different.
let bopomofoRhymeSymbols: [BopomofoRhyme: String] = [
    .a: "ㄚ", .o: "ㄛ", .e: "ㄜ", .ê: "ㄝ", .ai: "ㄞ", .ei: "ㄟ", .ao: "ㄠ", .ou: "ㄡ",
    .an: "ㄢ", .en: "ㄣ", .ang: "ㄤ", .eng: "ㄥ", .er: "ㄦ", .m: "ㄇ", .n: "ㄋ", .ng: "ㄫ",
]

/// How each final divides into a medial and a rhyme.
///
/// The division is phonological. `in` is ㄧㄣ, and `iong` is ㄩㄥ, a ü medial
/// despite the i in the spelling.
let bopomofoFinalParts: [(final: Final, medial: BopomofoMedial, rhyme: BopomofoRhyme)] = [
    (.a, .none, .a), (.o, .none, .o), (.e, .none, .e), (.ê, .none, .ê), (.er, .none, .er),
    (.ai, .none, .ai), (.ei, .none, .ei), (.ao, .none, .ao), (.ou, .none, .ou),
    (.an, .none, .an), (.en, .none, .en), (.ang, .none, .ang), (.eng, .none, .eng),
    (.ong, .u, .eng),
    (.i, .i, .none), (.ia, .i, .a), (.io, .i, .o), (.ie, .i, .ê), (.iao, .i, .ao),
    (.iou, .i, .ou), (.ian, .i, .an), (.in, .i, .en), (.iang, .i, .ang), (.ing, .i, .eng),
    (.iong, .ü, .eng),
    (.u, .u, .none), (.ua, .u, .a), (.uo, .u, .o), (.uai, .u, .ai), (.uei, .u, .ei),
    (.uan, .u, .an), (.uen, .u, .en), (.uang, .u, .ang), (.ueng, .u, .eng),
    (.ü, .ü, .none), (.üe, .ü, .ê), (.üan, .ü, .an), (.ün, .ü, .en),
    (.m, .none, .m), (.n, .none, .n), (.ng, .none, .ng),
]

/// The parts of one final.
func bopomofoPartsOf(_ final: Final) -> (medial: BopomofoMedial, rhyme: BopomofoRhyme) {
    let parts = bopomofoFinalParts.first { $0.final == final }!
    return (parts.medial, parts.rhyme)
}

/// The initials whose syllable with an i final is written as the initial
/// alone (知 is ㄓ, not ㄓㄧ).
let emptyRhymeInitials: Set<Initial> = [.zh, .ch, .sh, .r, .z, .c, .s]

/// The symbol 儿化 is written with, the same letter as the rhyme of 兒 ér.
let bopomofoErhuaSymbol = "ㄦ"

/// The mark each tone takes.
///
/// The neutral tone's dot goes before the syllable and the other four after
/// it, but before a 儿化 ㄦ (哪儿 nǎr is ㄋㄚˇㄦ).
let bopomofoToneMarks: [Tone: String] = [
    .first: "ˉ", .second: "ˊ", .third: "ˇ", .fourth: "ˋ", .neutral: "˙",
]

/// The tone each mark stands for, including the ASCII shapes a keyboard
/// produces.
let bopomofoTonesByMark: [ExactString: Tone] = [
    ExactString("ˉ"): .first,
    ExactString("¯"): .first,
    ExactString("ˊ"): .second,
    ExactString("´"): .second,
    ExactString("ˇ"): .third,
    ExactString("ˋ"): .fourth,
    ExactString("`"): .fourth,
    ExactString("˙"): .neutral,
    ExactString("·"): .neutral,
]
