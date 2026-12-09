// The port of pinyinjs's src/orthography/listed-words.ts: reading a listed
// name's pinyin into the words it writes.

/// One written word of a listed text.
struct ListedWord: Sendable {
    let text: String
    let reading: [Syllable]
    let isProperNoun: Bool
}

/// The error `listedWords` throws where a table entry's pinyin does not spell
/// its text (pinyinjs throws an `Error` with this message).
struct ListedWordsError: Error {
    let message: String
}

/// Cut a listed text into the words its pinyin writes.
///
/// Throws where the pinyin does not read one syllable per character.
func listedWords(_ text: String, _ pinyin: String) throws -> [ListedWord] {
    let characters = toCharacters(text)
    var at = 0
    // `split(" ")`, by code unit and keeping empty pieces.
    let pieces = pinyin.utf16
        .split(separator: 0x20, omittingEmptySubsequences: false)
        .map { String(decoding: Array($0), as: UTF16.self) }
    let words = pieces.map { written in
        let reading = (readWord(written) ?? []).map { syllable in
            var toned = syllable
            toned.tone = syllable.tone ?? .neutral
            return toned
        }
        let word = ListedWord(
            text: characters.jsSlice(at, at + reading.count).joined(),
            reading: reading,
            isProperNoun: !written.isIdentical(to: written.lowercased())
        )
        at += reading.count
        return word
    }
    if at != characters.count || words.contains(where: { $0.text.isEmpty }) {
        throw ListedWordsError(message: "\(pinyin) does not spell \(text)")
    }
    return words
}

/// Whether a position counted from a start was hinted, given the run's hinted
/// positions.
func hintedFrom(_ hinted: Set<Int>, _ start: Int) -> (Int) -> Bool {
    { position in hinted.contains(start + position) }
}

/// A listed text's words, keeping the decode's syllable wherever a caller
/// asserted one.
///
/// 藏王 hinted `cáng` keeps `cáng` and still takes the table's capital and
/// spacing. Where the decode did not read one syllable per character, a hinted
/// text is left alone.
func keepingHinted(
    _ listed: [ListedWord],
    _ covered: [DecodedWord],
    _ isHinted: (Int) -> Bool
) -> [ListedWord]? {
    let decoded = covered.flatMap(\.reading)
    let length = listed.reduce(0) { sum, word in sum + word.reading.count }
    let hasHint = (0..<length).map { at in isHinted(at) }.contains(true)
    if !hasHint {
        return listed
    }
    if decoded.count != length {
        return nil
    }
    var at = 0
    return listed.map { word in
        ListedWord(
            text: word.text,
            reading: word.reading.map { syllable in
                let kept = isHinted(at) ? (decoded[js: at] ?? syllable) : syllable
                at += 1
                return kept
            },
            isProperNoun: word.isProperNoun
        )
    }
}
