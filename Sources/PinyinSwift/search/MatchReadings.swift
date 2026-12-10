// The port of pinyinjs's src/search/match-readings.ts.

/// What each character of a haystack can be read as, asked once per position.
struct CharacterReadings {
    private let dictionary: PinyinDictionary
    private let characters: [String]
    private var readings: [Int: [[Syllable]]] = [:]

    init(_ dictionary: PinyinDictionary, _ characters: [String]) {
        self.dictionary = dictionary
        self.characters = characters
    }

    /// Every reading a character offers, likeliest first.
    ///
    /// The character is canonicalised, so a Hong Kong glyph form is matched by
    /// the readings of the key it folds to. The 國語 readings go on the end
    /// where they differ, so 和 answers to `han` as well as to `he`.
    mutating func at(_ at: Int) -> [[Syllable]] {
        if let held = readings[at] {
            return held
        }
        let character = toCanonicalGlyphs(characters[js: at] ?? "")
        let found = dictionary.readingsOf(character)
        let entry = dictionary.lookup(character)
        var all = found
        var taiwan: [[Syllable]] = []
        if let reading = entry?.taiwanReading {
            taiwan.append(reading)
        }
        taiwan += entry?.taiwanAlternates ?? []
        for reading in taiwan where !all.contains(where: { isSameReading($0, reading) }) {
            all.append(reading)
        }
        readings[at] = all
        return all
    }

    /// Every reading the query could be accounting for at a character.
    ///
    /// One per reading, and where an 儿 follows, one more per reading carrying
    /// the r suffix that 儿 stands for, covering both characters.
    mutating func candidatesAt(_ at: Int) -> [Candidate] {
        let readings = self.at(at)
        let plain = readings.enumerated().map { rank, reading in
            Candidate(reading: reading, rank: rank, characters: 1)
        }
        if !isErCharacter(characters[js: at + 1] ?? "") {
            return plain
        }
        return plain
            + readings.enumerated().compactMap { rank, reading in
                guard let last = reading.last, !last.erhua else {
                    return nil
                }
                return Candidate(
                    reading: Array(reading.dropLast()) + [withErhua(last)],
                    rank: rank,
                    characters: 2
                )
            }
    }
}
