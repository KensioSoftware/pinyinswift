// The port of pinyinjs's src/transcription/wade-giles-index.ts.

/// Spellings that are correct Wade-Giles but are not the ones written here.
///
/// Writing picks one form, and reading takes either.
private let variantSpellings: [(spelling: String, pinyin: String)] = [
    // 一 yī: `i` is the older and commoner form, `yi` follows pinyin.
    ("yi", "yi"),
    // 俄 é: `o` is attested but collides with 哦 ō, so `ê` is written and `o`
    // is only read.
    ("o", "e"),
    // 戳 chuō: regular in the series with 桌 `cho`, but `chʻuo` is also
    // written.
    ("ch\(wadeGilesApostrophe)uo", "chuo"),
]

/// How each mark is written once it has been dropped.
let wadeGilesDroppedMarks: [Unicode.Scalar: String] = [
    "'": "",
    "ê": "e",
    "ŭ": "u",
    "ü": "u",
]

/// Strip the marks that fall off Wade-Giles in the wild: the aspiration
/// apostrophe and the three diacritics, all at once.
func withoutWadeGilesMarks(_ spelling: String) -> String {
    var scalars = String.UnicodeScalarView()
    for scalar in spelling.unicodeScalars {
        if let dropped = wadeGilesDroppedMarks[scalar] {
            scalars.append(contentsOf: dropped.unicodeScalars)
        } else {
            scalars.append(scalar)
        }
    }
    return String(scalars)
}

/// One Wade-Giles spelling and the syllable it stands for.
struct Spelt: Sendable {
    let spelling: String
    let syllable: Syllable
}

/// The Wade-Giles indexes, keyed as written and with the marks stripped.
struct WadeGilesIndex: Sendable {
    let exact: [ExactString: [Spelt]]
    let loose: [ExactString: [Spelt]]
}

/// Whether two syllables differ only in their tone, which none of the indexed
/// ones carry.
func isSameWadeGilesSyllable(_ one: Syllable, _ other: Syllable) -> Bool {
    one.initial == other.initial && one.final == other.final
}

/// Every syllable each Wade-Giles spelling can stand for, built from the
/// attested inventory so that nothing outside the syllabary can be read.
private func buildIndex() -> WadeGilesIndex {
    var exact: [ExactString: [Spelt]] = [:]
    var loose: [ExactString: [Spelt]] = [:]

    // A spelling of nil means "whatever this module would write". The variants
    // carry theirs.
    let sources: [(spelling: String?, pinyin: String)] =
        orderedDictionarySyllables.map { (nil, $0) }
        + variantSpellings.map { ($0.spelling, $0.pinyin) }

    var spelt: [Spelt] = []
    for (spelling, pinyin) in sources {
        guard let syllable = readSyllable(pinyin) else {
            continue
        }
        spelt.append(
            Spelt(spelling: spelling ?? writeWadeGilesSpelling(syllable), syllable: syllable))
    }

    func add(_ one: Spelt, _ key: String, to index: inout [ExactString: [Spelt]]) {
        let key = ExactString(key)
        guard let found = index[key] else {
            index[key] = [one]
            return
        }
        if found.allSatisfy({ !isSameWadeGilesSyllable($0.syllable, one.syllable) }) {
            index[key]!.append(one)
        }
    }
    for one in spelt {
        add(one, one.spelling, to: &exact)
        add(one, withoutWadeGilesMarks(one.spelling), to: &loose)
    }
    return WadeGilesIndex(exact: exact, loose: loose)
}

let wadeGilesIndex = buildIndex()
