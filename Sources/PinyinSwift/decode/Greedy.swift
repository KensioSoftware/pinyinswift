// The port of pinyinjs's src/decode/greedy.ts.

private let greedyLongestWord = 16

/// The longest dictionary word starting at a position.
private func longestMatchAt(
    _ dictionary: PinyinDictionary,
    _ characters: [String],
    _ at: Int
) -> DecodedWord? {
    var matched: DecodedWord?
    var candidate = ""
    var length = 0
    while length < greedyLongestWord && at + length < characters.count {
        candidate += characters[at + length]
        if !dictionary.hasPrefix(candidate) {
            return matched
        }
        if let entry = dictionary.lookup(candidate) {
            matched = DecodedWord(
                text: candidate,
                reading: entry.reading,
                isProperNoun: entry.isProperNoun,
                partOfSpeech: entry.partOfSpeech,
                isKnown: true
            )
        }
        length += 1
    }
    return matched
}

/// Decode a run by taking the longest dictionary word at each position.
///
/// The baseline the lattice decoder is measured against.
func decodeGreedily(_ dictionary: PinyinDictionary, _ run: String) -> [DecodedWord] {
    let characters = toCharacters(run)
    var words: [DecodedWord] = []
    var at = 0
    while at < characters.count {
        guard let matched = longestMatchAt(dictionary, characters, at) else {
            words.append(
                DecodedWord(
                    text: characters[at], reading: [], isProperNoun: false, partOfSpeech: "",
                    isKnown: false))
            at += 1
            continue
        }
        words.append(matched)
        at += characterCount(matched.text)
    }
    return words
}
