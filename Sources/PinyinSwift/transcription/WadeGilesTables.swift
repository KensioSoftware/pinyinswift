// The port of pinyinjs's src/transcription/wade-giles-tables.ts.

/// The mark Wade-Giles writes aspiration with.
///
/// ASCII, because that is what a keyboard produces. The turned comma ʻ of the
/// original is read back but not written.
let wadeGilesApostrophe = "'"

/// Every shape the aspiration mark is written with in the wild.
let wadeGilesApostrophes: Set<Unicode.Scalar> = [
    "'", "ʻ", "ʼ", "\u{2018}", "\u{2019}", "`", "´", "ʹ",
]

/// How each initial is spelled.
///
/// Wade-Giles writes the unaspirated stop with the plain letter, so pinyin b
/// is `p` and pinyin p is `pʻ`.
let wadeGilesInitialSpellings: [Initial: String] = [
    .b: "p",
    .p: "p\(wadeGilesApostrophe)",
    .m: "m",
    .f: "f",
    .d: "t",
    .t: "t\(wadeGilesApostrophe)",
    .n: "n",
    .l: "l",
    .g: "k",
    .k: "k\(wadeGilesApostrophe)",
    .h: "h",
    .j: "ch",
    .q: "ch\(wadeGilesApostrophe)",
    .x: "hs",
    .zh: "ch",
    .ch: "ch\(wadeGilesApostrophe)",
    .sh: "sh",
    .r: "j",
    .z: "ts",
    .c: "ts\(wadeGilesApostrophe)",
    .s: "s",
]

/// How z, c and s are spelled before the empty rhyme: 資 zī is `tzŭ` and 私 sī
/// is `ssŭ`.
let wadeGilesSibilantSpellings: [Initial: String] = [
    .z: "tz",
    .c: "tz\(wadeGilesApostrophe)",
    .s: "ss",
]

/// How each final is spelled after an initial.
///
/// `ueng` never occurs after one, and is written with the form the pattern
/// would give it.
let wadeGilesFinalSpellings: [Final: String] = [
    .a: "a",
    .o: "o",
    .e: "ê",
    .ê: "eh",
    .er: "êrh",
    .ai: "ai",
    .ei: "ei",
    .ao: "ao",
    .ou: "ou",
    .an: "an",
    .en: "ên",
    .ang: "ang",
    .eng: "êng",
    .ong: "ung",
    .i: "i",
    .ia: "ia",
    .io: "io",
    .ie: "ieh",
    .iao: "iao",
    .iou: "iu",
    .ian: "ien",
    .in: "in",
    .iang: "iang",
    .ing: "ing",
    .iong: "iung",
    .u: "u",
    .ua: "ua",
    .uo: "uo",
    .uai: "uai",
    .uei: "ui",
    .uan: "uan",
    .uen: "un",
    .uang: "uang",
    .ueng: "uêng",
    .ü: "ü",
    .üe: "üeh",
    .üan: "üan",
    .ün: "ün",
    .m: "m",
    .n: "n",
    .ng: "ng",
]

/// How each final is spelled with no initial in front of it.
///
/// 一 yī is `i` and 有 yǒu is `yu`, which is also where 魚 yú's `yü` loses
/// its diaeresis and collides. Finals that cannot stand alone keep their
/// after-initial spelling.
let wadeGilesZeroInitialSpellings: [Final: String] = wadeGilesFinalSpellings.merging(
    [
        .i: "i",
        .ia: "ya",
        .io: "yo",
        .ie: "yeh",
        .iao: "yao",
        .iou: "yu",
        .ian: "yen",
        .in: "yin",
        .iang: "yang",
        .ing: "ying",
        .iong: "yung",
        .u: "wu",
        .ua: "wa",
        .uo: "wo",
        .uai: "wai",
        .uei: "wei",
        .uan: "wan",
        .uen: "wên",
        .uang: "wang",
        .ueng: "wêng",
        .ü: "yü",
        .üe: "yüeh",
        .üan: "yüan",
        .ün: "yün",
    ]
) { _, zeroInitial in zeroInitial }

/// The initials after which the i final is the empty rhyme written `ih`.
let wadeGilesRetroflexInitials: Set<Initial> = [.zh, .ch, .sh, .r]

/// The initials after which it is the empty rhyme written `ŭ`.
let wadeGilesSibilantInitials: Set<Initial> = [.z, .c, .s]

/// The initials after which the e final is written `o` rather than `ê`.
let wadeGilesOForEInitials: Set<Initial> = [.g, .k, .h]

/// The initials after which `uo` loses its u: 作 zuò is `tso`, 若 ruò is `jo`.
///
/// sh is the exception: 說 shuō stays `shuo` while 桌 zhuō is `cho`.
let wadeGilesOForUoInitials: Set<Initial> = [.d, .t, .n, .l, .z, .c, .s, .zh, .ch, .r]

/// The initials after which `uei` keeps its middle vowel: 貴 guì is `kuei`.
let wadeGilesUeiInitials: Set<Initial> = [.g, .k]
