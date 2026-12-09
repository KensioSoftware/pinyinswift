// The port of pinyinjs's src/decode/segment.ts.

/// One word of a segmented text, or one stretch of text that is not Han.
public struct Segment: Hashable, Sendable {
    /// The text of the word, as it was written.
    public let text: String
    /// Where the word starts, in Unicode scalars from the start of the text.
    public let at: Int
    /// The word's reading, empty for text that is not Han.
    public let reading: [Syllable]
    /// The part-of-speech tag the dictionary gives the word, or the empty
    /// string.
    public let partOfSpeech: String
    public let isProperNoun: Bool
    /// Whether the dictionary holds the word.
    public let isKnown: Bool
}

extension PinyinDictionary {
    /// Divide a text into words, each with its reading.
    ///
    /// The words are the decode's own, before any orthographic grouping:
    /// 看了 is two segments, 看 and 了. Text that is not Han is one segment
    /// per run, unread.
    public func segment(_ text: String) -> [Segment] {
        let runs = splitRuns(text)
        let said: [String] = runs.enumerated().map { at, run in
            run.isHan
                ? "" : (readNumbersIn(run.text, surroundingCharacters(runs, at)).last?.hanzi ?? "")
        }
        var segments: [Segment] = []
        var at = 0
        for (index, run) in runs.enumerated() {
            guard run.isHan else {
                segments.append(
                    Segment(
                        text: run.text, at: at, reading: [], partOfSpeech: "", isProperNoun: false,
                        isKnown: false))
                at += characterCount(run.text)
                continue
            }
            for word in decodeRun(self, run.text, readingRules, said[js: index - 1] ?? "") {
                segments.append(
                    Segment(
                        text: word.text,
                        at: at,
                        reading: word.reading,
                        partOfSpeech: word.partOfSpeech,
                        isProperNoun: word.isProperNoun,
                        isKnown: word.isKnown
                    ))
                at += characterCount(word.text)
            }
        }
        return segments
    }
}
