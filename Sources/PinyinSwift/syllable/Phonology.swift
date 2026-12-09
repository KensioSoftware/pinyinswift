// The port of pinyinjs's src/syllable/phonology.ts and final-tables.ts.

/// A Mandarin initial (声母), or ``zero`` for a syllable without one (零声母).
public enum Initial: String, CaseIterable, Hashable, Sendable {
    case zero = ""
    case b, p, m, f, d, t, n, l, g, k, h, j, q, x
    case zh, ch, sh, r, z, c, s

    /// The initials longest first, so that a prefix match finds zh, ch and sh
    /// before z, c and s.
    static let longestFirst: [Initial] = [
        .zh, .ch, .sh, .b, .p, .m, .f, .d, .t, .n, .l, .g, .k, .h, .j, .q, .x, .r, .z, .c, .s,
    ]

    /// Whether a written u after this initial is ü.
    ///
    /// j, q and x never take a true u-group final, so 居 ju is j + ü and 姑 gu
    /// is g + u.
    public var isPalatal: Bool {
        self == .j || self == .q || self == .x
    }
}

/// A Mandarin final (韵母) in its underlying form.
///
/// The underlying form is the one the phonology has, which pinyin does not
/// always write. 究 is j + iou though it is written jiu, and 居 is j + ü though
/// it is written ju. Bopomofo, Wade-Giles and IPA are table lookups from these
/// forms.
public enum Final: String, CaseIterable, Hashable, Sendable {
    case a, o, e, ê, er, ai, ei, ao, ou, an, en, ang, eng, ong
    case i, ia, ie, iao, iou, ian
    case `in`
    case iang, ing, iong
    case u, ua, uo, uai, uei, uan, uen, uang, ueng
    case ü, üe, üan, ün
    // Marginal finals, all of them confined to interjections.
    case io, m, n, ng
}

/// How each final is spelled when the syllable has no initial.
///
/// The i, u and ü groups take a y or w onset, and a few change shape. iou is
/// written you, and uei is written wei.
let zeroInitialSpellings: [Final: String] = [
    .i: "yi", .ia: "ya", .ie: "ye", .iao: "yao", .iou: "you", .ian: "yan", .in: "yin",
    .iang: "yang", .ing: "ying", .iong: "yong",
    .u: "wu", .ua: "wa", .uo: "wo", .uai: "wai", .uei: "wei", .uan: "wan", .uen: "wen",
    .uang: "wang", .ueng: "weng",
    .ü: "yu", .üe: "yue", .üan: "yuan", .ün: "yun",
    .io: "yo",
]

/// How each final is abbreviated after an initial. iou, uei and uen lose their
/// middle vowel.
let afterInitialSpellings: [Final: String] = [
    .iou: "iu",
    .uei: "ui",
    .uen: "un",
]

/// How a written final maps back to its underlying form after j, q or x,
/// where a written u is ü.
let palatalFinals: [String: Final] = [
    "u": .ü,
    "ue": .üe,
    "uan": .üan,
    "un": .ün,
]

/// How a written final maps back to its underlying form after any other
/// initial.
let abbreviatedFinals: [String: Final] = [
    "iu": .iou,
    "ui": .uei,
    "un": .uen,
]

/// The reverse of ``zeroInitialSpellings``, for reading y- and w- forms.
let zeroInitialFinals: [String: Final] = Dictionary(
    uniqueKeysWithValues: zeroInitialSpellings.map { ($0.value, $0.key) }
)

/// The finals written as they are when they make up a syllable on their own.
///
/// Every other final takes a y or w onset with no initial, or never stands
/// alone (ong only follows an initial). Accepting only these keeps underlying
/// forms such as iou from passing as spellings.
let standaloneFinals: Set<Final> = [
    .a, .o, .e, .ê, .er, .ai, .ei, .ao, .ou, .an, .en, .ang, .eng, .m, .n, .ng,
]
