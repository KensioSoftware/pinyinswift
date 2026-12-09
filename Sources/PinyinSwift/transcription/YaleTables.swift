// The port of pinyinjs's src/transcription/yale-tables.ts.

/// How Yale spells each initial.
///
/// The aspiration pairs read as English does: pinyin b is `b` and pinyin p is
/// `p`. The palatals borrow the retroflex letters, since the two series never
/// contrast, except for x. `sy` keeps 西 `syi` apart from 詩 `shr`.
let yaleInitialSpellings: [Initial: String] = [
    .b: "b", .p: "p", .m: "m", .f: "f",
    .d: "d", .t: "t", .n: "n", .l: "l",
    .g: "g", .k: "k", .h: "h",
    .j: "j", .q: "ch", .x: "sy",
    .zh: "j", .ch: "ch", .sh: "sh", .r: "r",
    .z: "dz", .c: "ts", .s: "s",
]

/// How Yale spells each final after an initial.
///
/// The i and ü groups are written with y and the u group with w. 家 jiā is
/// `jya` and 呀 ya is `ya`, the same final spelled the same way.
func yaleFinalSpelling(_ final: Final) -> String {
    switch final {
    case .a: "a"
    case .o: "o"
    case .e: "e"
    case .ê: "e"
    case .er: "er"
    case .ai: "ai"
    case .ei: "ei"
    case .ao: "au"
    case .ou: "ou"
    case .an: "an"
    case .en: "en"
    case .ang: "ang"
    case .eng: "eng"
    case .ong: "ung"
    case .i: "i"
    case .ia: "ya"
    case .io: "yo"
    case .ie: "ye"
    case .iao: "yau"
    case .iou: "you"
    case .ian: "yan"
    case .in: "in"
    case .iang: "yang"
    case .ing: "ing"
    case .iong: "yung"
    case .u: "u"
    case .ua: "wa"
    case .uo: "wo"
    case .uai: "wai"
    case .uei: "wei"
    case .uan: "wan"
    case .uen: "wun"
    case .uang: "wang"
    case .ueng: "weng"
    case .ü: "yu"
    case .üe: "ywe"
    case .üan: "ywan"
    case .ün: "yun"
    case .m: "m"
    case .n: "n"
    case .ng: "ng"
    }
}

/// The five finals Yale spells differently with no initial in front of them.
///
/// 文 wen is the odd one. After an initial the same final is `wun` (敦 dwun),
/// because there the w is the medial and not the onset.
let yaleZeroInitialSpellings: [Final: String] = [
    .i: "yi",
    .in: "yin",
    .ing: "ying",
    .u: "wu",
    .uen: "wen",
]

/// The initials after which pinyin's -o final is really -uo, and Yale writes
/// it so: 波 bō is `bwo`, and 咯 lo is `lo`.
let yaleLabialInitials: Set<Initial> = [.b, .p, .m, .f]

/// The letter Yale writes the empty rhyme with after each series.
///
/// 知 is `jr` and 資 is `dz`. Where the initial already ends in the letter it
/// is not written twice, so 日 rì is `r` and 字 zì is `dz`.
let yaleEmptyRhymeLetters: [Initial: String] = [
    .zh: "r", .ch: "r", .sh: "r", .r: "r",
    .z: "z", .c: "z", .s: "z",
]

/// The 儿化 suffix, which Yale writes as pinyin does.
let yaleErhuaSuffix = "r"
