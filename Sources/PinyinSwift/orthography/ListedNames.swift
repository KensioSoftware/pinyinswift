// The port of pinyinjs's src/orthography/listed-names.ts: names no source
// lists, with how each is written.
//
// 郑板桥嫁女 and 蒋干盗书 are 歇后语 about historical figures that neither source
// lists, and nothing around their words says a name runs through them. So the
// names are listed, each with the pinyin it is written in, which settles the
// reading as well as the capitals and the spaces. Keep this small.

/// The words of every listed text, cut once. (pinyinjs's `LISTED_WORDS`,
/// renamed so as not to shadow the `listedWords` function.)
private let listedWordTable: [String: [ListedWord]] = Dictionary(
    listedNames.entries.map { entry in
        // The table is checked by pinyinjs's tests; a bad entry throws there.
        // swiftlint:disable:next force_try
        (entry.key, try! listedWords(entry.key, entry.value))
    },
    uniquingKeysWith: { _, last in last }
)

/// The longest listed text, in characters.
private let longestListed: Int = listedNames.keys.map { characterCount($0) }.max()!

/// 郑板桥 is `Zhèng Bǎnqiáo` and 藏王 `Zàngwáng`, as the table writes them.
///
/// A listed text has to start and end on a word boundary. The words inside it
/// are replaced with the table's, readings and capitals included. Runs after
/// `loneName`, which would otherwise take the capital off 秦 in 亡秦必楚.
let listedName = GroupingRule(
    name: "listed-name",
    apply: { words, _, context in
        let hinted = context?.hinted ?? Set<Int>()
        var named: [DecodedWord] = []
        var offset = 0
        var at = 0
        while at < words.count {
            defer { at += 1 }
            guard let word = words[js: at] else {
                continue
            }
            let matched = listedFrom(words, at, hintedFrom(hinted, offset))
            let consumed = words.jsSlice(at, at + 1 + (matched?.consumed ?? 0))
            named.append(contentsOf: matched?.words ?? [word])
            offset += characterCount(consumed.map(\.text).joined())
            at += matched?.consumed ?? 0
        }
        return named
    }
)

/// The listed text that starts at a word, written as the table writes it, with
/// how many words after the first it consumed.
private func listedFrom(
    _ words: [DecodedWord],
    _ at: Int,
    _ isHinted: (Int) -> Bool
) -> (words: [DecodedWord], consumed: Int)? {
    var text = ""
    var end = at
    while end < words.count {
        defer { end += 1 }
        text += words[js: end]?.text ?? ""
        if characterCount(text) > longestListed {
            return nil
        }
        let listed = listedWordTable[text]
        let covered = words.jsSlice(at, end + 1)
        let written = listed.flatMap { keepingHinted($0, covered, isHinted) }
        if let written {
            let isKnown = covered.allSatisfy(\.isKnown)
            return (
                written.map { word in
                    DecodedWord(
                        text: word.text,
                        reading: word.reading,
                        isProperNoun: word.isProperNoun,
                        partOfSpeech: word.isProperNoun ? "nr" : "",
                        isKnown: isKnown
                    )
                },
                end - at
            )
        }
    }
    return nil
}
