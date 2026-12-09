// The port of pinyinjs's src/decode/bu-complements.ts.
//
// The words that decide whether a 不 is toneless, the tests on a single word
// that read them, and the step that drops the tone. NeutralBu.swift puts them
// together over a run.

/// What can follow 不 inside a word to make it a potential complement, from
/// the dictionary's X不Y words: 忍不住, 买不起, 来不及, 看不见 and the like.
///
/// Left out on purpose: 是 (可不是, 赔不是), 成, 如, 然, 错 and 透.
private let wordComplements: Set<String> = Set(
    toCharacters("得住上起过過了到着著及定清去开開通下来來准準懂出见見动動倒尽盡齐齊拢攏")
)

/// Words whose 不 is toneless though nothing after it is a complement.
private let lexicalised: Set<String> = [
    "差不多",
    "差不离",
    "差不離",
    "冷不丁",
    "冷不防",
    "猛不防",
]

/// Characters before 不 that are not the verb of a complement: 只不过,
/// 无不及, 眼不见.
private let notVerbs: Set<String> = Set(toCharacters("只無无眼獨独"))

/// The part-of-speech tag of a 成语, whose 不 keeps its tone: 迫不及待.
private let idiomTag = "i"

/// What can follow a standalone 不 as the complement of the verb before it.
///
/// Narrower than the in-word list, because across words the verb may take a
/// whole clause: 我决定不去了 is `bú qù`.
let crossComplements: Set<String> = Set(
    toCharacters("住起及动動完见見到掉清惯慣下出开開")
        + [
            "出来",
            "出來",
            "起来",
            "起來",
            "下来",
            "下來",
            "下去",
        ]
)

/// The final and tone of a result a decode rule has already read:
/// TypeScript's `Pick<Syllable, "final" | "tone">`.
struct BuReadResult: Hashable, Sendable {
    let final: Final
    let tone: Tone?
}

/// The results a decode rule has already read as a potential complement:
/// 睡不着's 着 `zháo` and 吃不了's 了 `liǎo`.
let readResults: [String: BuReadResult] = [
    "着": BuReadResult(final: .ao, tone: .second),
    "著": BuReadResult(final: .ao, tone: .second),
    "了": BuReadResult(final: .iao, tone: .third),
]

/// Whether the 不 of a word, its second character, is toneless.
func isWordComplement(_ word: DecodedWord) -> Bool {
    let characters = toCharacters(word.text)
    if characters.count < 3 || characters[js: 1] != buCharacter {
        return false
    }
    if lexicalised.contains(characters.jsSlice(0, 3).joined()) {
        return true
    }
    let verb = characters[js: 0] ?? ""
    let result = characters[js: 2] ?? ""
    return word.partOfSpeech != idiomTag
        && verb != result
        && wordComplements.contains(result)
        && !notVerbs.contains(verb)
}

/// Whether a word's reading is the result a rule has already read.
func isReadResult(_ word: DecodedWord) -> Bool {
    let expected = readResults[word.text]
    let syllable = word.reading[js: 0]
    return expected != nil
        && syllable?.final == expected!.final
        && syllable!.tone == expected!.tone
}

/// A word every tier but core holds.
private let probeWord = "对不起"

/// Whether the dictionary holds words at all.
///
/// The core tier holds characters only, so it takes only the results the 着
/// and 了 rules have already read.
func holdsWords(_ dictionary: PinyinDictionary) -> Bool {
    dictionary.lookup(probeWord) != nil
}

/// A reading with one syllable made toneless.
///
/// The tone it had is kept as `originalTone`, which Gwoyeu Romatzyh spells
/// behind its dot: 对不起 is `duey.buh.chii`.
func withToneless(_ reading: [Syllable], _ at: Int) -> [Syllable] {
    reading.enumerated().map { index, syllable in
        guard index == at else {
            return syllable
        }
        var toneless = syllable
        toneless.tone = .neutral
        if syllable.tone != nil {
            toneless.originalTone = syllable.originalTone ?? syllable.tone
        }
        return toneless
    }
}
