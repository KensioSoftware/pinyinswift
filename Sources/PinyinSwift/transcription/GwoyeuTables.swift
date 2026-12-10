// The port of pinyinjs's src/transcription/gwoyeu-tables.ts.

/// How Gwoyeu Romatzyh spells each initial.
///
/// Nearly pinyin's own. The alveolar affricates are `tz` and `ts`, and the
/// palatals share `j`, `ch` and `sh` with the retroflexes: the following `i`
/// says which series it is.
let gwoyeuInitialSpellings: [Initial: String] = [
    .b: "b", .p: "p", .m: "m", .f: "f",
    .d: "d", .t: "t", .n: "n", .l: "l",
    .g: "g", .k: "k", .h: "h",
    .j: "j", .q: "ch", .x: "sh",
    .zh: "j", .ch: "ch", .sh: "sh", .r: "r",
    .z: "tz", .c: "ts", .s: "s",
]

/// How each final is spelled in the basic form.
///
/// Written out in full: `iou` and `uei`, `iu` for ü, `au` for ao, and `el` for
/// er.
let gwoyeuFinalSpellings: [Final: String] = [
    .a: "a", .o: "o", .e: "e", .ê: "è", .er: "el",
    .ai: "ai", .ei: "ei", .ao: "au", .ou: "ou",
    .an: "an", .en: "en", .ang: "ang", .eng: "eng", .ong: "ong",
    .i: "i", .ia: "ia", .io: "io", .ie: "ie", .iao: "iau", .iou: "iou",
    .ian: "ian", .in: "in", .iang: "iang", .ing: "ing", .iong: "iong",
    .u: "u", .ua: "ua", .uo: "uo", .uai: "uai", .uei: "uei",
    .uan: "uan", .uen: "uen", .uang: "uang", .ueng: "ueng",
    .ü: "iu", .üe: "iue", .üan: "iuan", .ün: "iun",
    .m: "m", .n: "n", .ng: "ng",
]

/// The initials after which the empty rhyme is written `-y`: 詩 shī is `shy`.
let gwoyeuEmptyRhymeInitials: Set<Initial> = [.zh, .ch, .sh, .r, .z, .c, .s]

/// The letter 儿化 is written with.
let gwoyeuErhuaSuffix = "l"

/// The rime each final takes once it is rhotacised, before the `-l`.
///
/// GR writes 儿化 as it is said: 玩儿 wánr is `wal`, 事儿 shìr is `shell`, and
/// 今儿 jīnr and 鸡儿 jīr are both `jiel`.
let rhotacisedRimes: [Final: String] = [
    .a: "a", .o: "o", .e: "e", .ê: "è",
    // 兒 is already the rhotic syllable. Nothing else attaches to it.
    .er: "el",
    .ai: "a", .ei: "e", .ao: "au", .ou: "ou",
    .an: "a", .en: "e", .ang: "ang", .eng: "eng", .ong: "ong",
    .i: "ie", .ia: "ia", .io: "io", .ie: "ie", .iao: "iau", .iou: "iou",
    .ian: "ia", .in: "ie", .iang: "iang", .ing: "ieng", .iong: "iong",
    .u: "u", .ua: "ua", .uo: "uo", .uai: "ua", .uei: "ue",
    .uan: "ua", .uen: "ue", .uang: "uang", .ueng: "ueng",
    .ü: "iue", .üe: "iue", .üan: "iua", .ün: "iue",
    // The syllabic nasals, which GR does not spell at all.
    .m: "m", .n: "n", .ng: "ng",
]

/// The rhotacised rime of the empty rhyme, which `-y` becomes.
let rhotacisedEmptyRhyme = "e"

/// The last tone in which a final writes an apostrophe before the `-l`.
///
/// `e`, `ie` and `üe` rhotacised collide with rimes that were already there,
/// and the apostrophe keeps them apart.
let apostropheTones: [Final: Tone] = [.e: .third, .ie: .second, .üe: .second]

/// The apostrophe those three finals take.
let gwoyeuApostrophe = "'"
