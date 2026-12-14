// The port of pinyinjs's src/orthography/durative-phrases.ts.

/// The durative particle in both scripts.
private let durative: Set<String> = ["着", "著"]

/// 走着瞧 is `zǒuzhe qiáo` and 看着办 `kànzhe bàn`.
///
/// The dictionary holds a few phrases of a verb, 着 and a second verb. 6.1.2.1
/// joins 着 to the verb before it, and the verb after is a word of its own. A
/// 着 read `zháo` or `zhuó` is a complement or part of a word (用不着,
/// 不着边际), and is left alone.
let durativePhrases = GroupingRule(
    name: "durative-phrases",
    apply: { words, _, _ in
        words.flatMap { word -> [DecodedWord] in
            let characters = toCharacters(word.text)
            let particle = word.reading[js: 1]
            if characters.count != 3
                || word.reading.count != 3
                || !durative.contains(characters[1])
                || particle?.tone != .neutral
                || particle?.final != .e
            {
                return [word]
            }
            return splitAt(word, 2).map { [$0.0, $0.1] } ?? [word]
        }
    }
)
