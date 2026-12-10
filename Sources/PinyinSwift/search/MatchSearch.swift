// The port of pinyinjs's src/search/match-search.ts.

/// One query being read over one haystack.
///
/// A walk over the haystack's characters and the query's code units at once,
/// where each character may account for some of the query in more than one
/// way. Memoised on the pair of positions.
struct MatchSearch {
    private struct Position: Hashable {
        let at: Int
        let start: Int
    }

    private let dictionary: PinyinDictionary
    private let haystack: String
    private let characters: [String]
    private let query: [UInt16]
    private var readings: CharacterReadings
    /// The best path from each pair of positions, `nil` where there is none.
    private var paths: [Position: Path?] = [:]

    init(_ dictionary: PinyinDictionary, _ haystack: String, _ query: String) {
        self.dictionary = dictionary
        self.haystack = haystack
        characters = toCharacters(haystack)
        readings = CharacterReadings(dictionary, characters)
        self.query = Array(query.utf16)
    }

    /// The best way of reading the rest of the query from a character, or
    /// `nil`.
    private mutating func from(_ at: Int, _ offset: Int) -> Path? {
        let start = skipSeparators(query, offset)
        if start == query.count {
            return completePath
        }
        if at >= characters.count {
            return nil
        }
        let key = Position(at: at, start: start)
        if let held = paths[key] {
            return held
        }
        let found = read(at, start)
        paths[key] = .some(found)
        return found
    }

    /// Read one character, every way it can be read, and keep the best.
    private mutating func read(_ at: Int, _ start: Int) -> Path? {
        let candidates = readings.candidatesAt(at)
        if candidates.isEmpty {
            return cross(at, start)
        }

        var best: Path?
        for candidate in candidates {
            for chunk in chunksFor(query, start, candidate.reading) {
                guard let rest = from(at + candidate.characters, chunk.next) else {
                    continue
                }
                let score =
                    rest.score
                    + (chunk.isFull ? spelledOut * Double(candidate.characters) : 0)
                    - Double(candidate.rank) * rareReading
                if best == nil || score > best!.score {
                    let covered = (0..<candidate.characters).map {
                        Step(at: at + $0, isRead: true, from: start, next: chunk.next)
                    }
                    best = Path(steps: covered + rest.steps, score: score)
                }
            }
        }
        return best
    }

    /// Step over a character with no reading, which a match may span but not
    /// end on.
    private mutating func cross(_ at: Int, _ start: Int) -> Path? {
        guard let rest = from(at + 1, start) else {
            return nil
        }
        return Path(
            steps: [Step(at: at, isRead: false, from: start, next: start)] + rest.steps,
            score: rest.score - crossed
        )
    }

    /// Where the query matches at all, and how it reads at each place.
    private mutating func everyMatch() -> [Path] {
        var found: [Path] = []
        for at in characters.indices {
            if readings.at(at).isEmpty {
                continue
            }
            if let path = from(at, 0) {
                found.append(path)
            }
        }
        return found
    }

    /// The best match, or `nil` where the query matches nowhere.
    mutating func best() -> PinyinMatch? {
        let found = everyMatch()
        return found.isEmpty ? nil : bestMatch(dictionary, haystack, query, found)
    }
}
