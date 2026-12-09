// The port of pinyinjs's src/transcription/ipa-symbols.ts.

/// The IPA symbol each initial is transcribed with.
///
/// Pinyin b is [p], and pinyin p is [pʰ]. Nothing in Mandarin is voiced here.
let ipaInitialSymbols: [Initial: String] = [
    .b: "p", .p: "pʰ", .m: "m", .f: "f",
    .d: "t", .t: "tʰ", .n: "n", .l: "l",
    .g: "k", .k: "kʰ", .h: "x",
    .j: "tɕ", .q: "tɕʰ", .x: "ɕ",
    .zh: "ʈʂ", .ch: "ʈʂʰ", .sh: "ʂ", .r: "ʐ",
    .z: "ts", .c: "tsʰ", .s: "s",
]

/// The IPA symbols each final is transcribed with.
///
/// Pinyin writes one e for [ɤ], [ə] and [ɛ], and one i for [i] and [ɨ]. 天
/// tiān is [tʰiɛn] and 恩 ēn is [ən].
func ipaFinalSymbols(_ final: Final) -> String {
    switch final {
    case .a: "a"
    case .o: "ɔ"
    case .e: "ɤ"
    case .ê: "ɛ"
    case .er: "aɚ"
    case .ai: "ai"
    case .ei: "ei"
    case .ao: "au"
    case .ou: "ou"
    case .an: "an"
    case .en: "ən"
    case .ang: "aŋ"
    case .eng: "əŋ"
    case .ong: "ʊŋ"
    case .i: "i"
    case .ia: "ia"
    case .io: "iɔ"
    case .ie: "ie"
    case .iao: "iau"
    case .iou: "iou"
    case .ian: "iɛn"
    case .in: "in"
    case .iang: "iaŋ"
    case .ing: "iŋ"
    case .iong: "iʊŋ"
    case .u: "u"
    case .ua: "ua"
    case .uo: "uo"
    case .uai: "uai"
    case .uei: "uei"
    case .uan: "uan"
    case .uen: "uən"
    case .uang: "uaŋ"
    case .ueng: "uəŋ"
    case .ü: "y"
    case .üe: "ye"
    case .üan: "yɛn"
    case .ün: "yn"
    case .m: "m\u{0329}"
    case .n: "n\u{0329}"
    case .ng: "ŋ\u{030D}"
    }
}

/// The initials after which the i final is the empty rhyme [ɨ].
let ipaEmptyRhymeInitials: Set<Initial> = [.zh, .ch, .sh, .r, .z, .c, .s]

/// The initials after which pinyin's -o final is [uo], not [ɔ].
let ipaLabialInitials: Set<Initial> = [.b, .p, .m, .f]

/// What 儿化 adds.
///
/// A suffix, which is an approximation. 玩儿 wánr is [wɑɚ̯] with the nasal
/// gone, and modelling that needs a table of fused forms this module does not
/// have.
let ipaErhuaSuffix = "ɚ"

/// The Chao tone letters each tone is written with, in tone order. The
/// neutral tone has none.
let ipaToneLetters: [(Tone, String)] = [
    (.first, "˥"),
    (.second, "˧˥"),
    (.third, "˨˩˦"),
    (.fourth, "˥˩"),
    (.neutral, ""),
]

/// How an IPA syllable writes its tone.
public enum IpaTones: String, CaseIterable, Hashable, Sendable {
    /// Chao's tone letters, the standard notation.
    case letters
    /// Chao's pitch numerals (55, 35, 214, 51), for a plain ASCII field.
    case numbers
    /// No tone.
    case plain = "none"
}

/// How to write the IPA.
public struct IpaOptions: Hashable, Sendable {
    /// How the tone is written. Defaults to ``IpaTones/letters``.
    public var tones: IpaTones

    public init(tones: IpaTones = .letters) {
        self.tones = tones
    }
}

/// The pitch value each tone is numbered with, in tone order.
let ipaToneNumbers: [(Tone, String)] = [
    (.first, "55"),
    (.second, "35"),
    (.third, "214"),
    (.fourth, "51"),
    (.neutral, ""),
]
