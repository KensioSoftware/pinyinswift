// The port of pinyinjs's src/orthography/place-grouping.ts: joining a place
// name to the generic that names its kind.

/// The generic half of an administrative place name, in both scripts.
private let administrativeGenerics: Set<String> = [
    "市",
    "省",
    "县",
    "縣",
    "区",
    "區",
    "镇",
    "鎮",
    "乡",
    "鄉",
    "村",
    "州",
]

/// Fold every word a predicate accepts into the word before it.
func joinBackwards(
    _ words: [DecodedWord],
    _ isAttached: (DecodedWord, DecodedWord) -> Bool
) -> [DecodedWord] {
    var grouped: [DecodedWord] = []
    for word in words {
        let head = grouped.jsAt(-1)
        if let head, isAttached(word, head) {
            grouped[grouped.count - 1] = join(head, word)
            continue
        }
        grouped.append(word)
    }
    return grouped
}

/// A place name's generic half is written separately, and capitalised.
///
/// GB/T 16159 专名和通名分写: 南京市 is `Nánjīng Shì`. The word must be tagged
/// a place name and the part before the generic must itself be a word. A
/// two-character name is never touched, so 上海 stays `Shànghǎi`.
let placeGenerics = GroupingRule(
    name: "place-generics",
    apply: { words, dictionary, _ in
        words.flatMap { word -> [DecodedWord] in
            let characters = toCharacters(word.text)
            let generic = characters.jsAt(-1) ?? ""
            if word.partOfSpeech != "ns"
                || characters.count < 3
                || !administrativeGenerics.contains(generic)
                || dictionary.lookup(characters.jsSlice(0, -1).joined()) == nil
            {
                return [word]
            }
            guard let split = splitAt(word, characters.count - 1) else {
                return [word]
            }
            // Both halves are capitalised: 通名 is part of the name.
            return [split.0, split.1].map { part in
                var proper = part
                proper.isProperNoun = true
                return proper
            }
        }
    }
)
