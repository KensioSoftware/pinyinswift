// The port of pinyinjs's src/orthography/rule.ts.

/// One 分词连写 rule, rewriting the words a decode produced.
struct GroupingRule: Sendable {
    let name: String
    let apply: @Sendable ([DecodedWord], PinyinDictionary, GroupingContext?) -> [DecodedWord]
}

/// The words of the runs a run reads on from, which a rule may read and never
/// rewrites.
///
/// The runs either side of a bracketed gloss read on from each other, and this
/// carries their words to the rules.
struct GroupingContext: Sendable {
    /// The words of the run before, across a gloss.
    let before: [DecodedWord]
    /// The words of the run after, across a gloss.
    let after: [DecodedWord]
    /// The positions in the run whose reading a caller asserted.
    let hinted: Set<Int>?
    /// Whether the punctuation after the run ends a sentence, as the 。 after
    /// 我了解了 does. A run with nothing after it has no ending to go by.
    let endsSentence: Bool?
    /// Whether the punctuation after the run ends a clause: a mark that ends
    /// a sentence, or a comma, semicolon or colon.
    let endsClause: Bool?
    /// The character written before the run, spaces aside, or the empty
    /// string where the run opens the text.
    let markBefore: String?
    /// The character written after the run, spaces aside, or the empty string
    /// where the run closes the text.
    let markAfter: String?

    init(
        before: [DecodedWord],
        after: [DecodedWord],
        hinted: Set<Int>? = nil,
        endsSentence: Bool? = nil,
        endsClause: Bool? = nil,
        markBefore: String? = nil,
        markAfter: String? = nil
    ) {
        self.before = before
        self.after = after
        self.hinted = hinted
        self.endsSentence = endsSentence
        self.endsClause = endsClause
        self.markBefore = markBefore
        self.markAfter = markAfter
    }
}

/// Join two decoded words into one.
///
/// The first word's flags carry, because it is the head: 看了 is the verb 看
/// with an aspect particle stuck to it.
func join(_ head: DecodedWord, _ tail: DecodedWord) -> DecodedWord {
    DecodedWord(
        text: head.text + tail.text,
        reading: head.reading + tail.reading,
        isProperNoun: head.isProperNoun,
        partOfSpeech: head.partOfSpeech,
        isKnown: head.isKnown && tail.isKnown,
        separator: head.separator
    )
}

/// Write a word as two halves with a hyphen between them.
///
/// The word is returned untouched where its reading cannot be cut: 儿化 has no
/// halves.
func hyphenate(_ word: DecodedWord, _ at: Int) -> [DecodedWord] {
    guard let split = splitAt(word, at) else {
        return [word]
    }
    let (head, tail) = split
    var hyphenated = tail
    hyphenated.separator = .hyphen
    return [head, hyphenated]
}

/// Divide a decoded word at every one of a list of character offsets.
///
/// The word comes back whole where its reading cannot be cut, or where an
/// offset is out of order or outside the word.
func divideAt(_ word: DecodedWord, _ offsets: [Int]) -> [DecodedWord] {
    let characters = toCharacters(word.text)
    if word.reading.count != characters.count {
        return [word]
    }
    let cuts = [0] + offsets + [characters.count]
    let isOrdered = cuts.enumerated().allSatisfy { index, at in
        index == 0 || at > (cuts[js: index - 1] ?? 0)
    }
    if !isOrdered || (offsets.jsAt(-1) ?? 0) >= characters.count {
        return [word]
    }
    return cuts.jsSlice(0, -1).enumerated().map { index, from in
        let to = cuts[js: index + 1] ?? characters.count
        let part = DecodedWord(
            text: characters.jsSlice(from, to).joined(),
            reading: word.reading.jsSlice(from, to),
            isProperNoun: word.isProperNoun,
            partOfSpeech: word.partOfSpeech,
            isKnown: word.isKnown
        )
        // Only the head keeps what was written in front of the word.
        if index == 0, let separator = word.separator {
            var head = part
            head.separator = separator
            return head
        }
        return part
    }
}

/// Split a decoded word into two at a character offset.
///
/// Only possible where the reading has one syllable per character, which 儿化
/// does not.
func splitAt(_ word: DecodedWord, _ at: Int) -> (DecodedWord, DecodedWord)? {
    let characters = toCharacters(word.text)
    if word.reading.count != characters.count {
        return nil
    }
    func part(_ from: Int, _ to: Int) -> DecodedWord {
        DecodedWord(
            text: characters.jsSlice(from, to).joined(),
            reading: word.reading.jsSlice(from, to),
            isProperNoun: word.isProperNoun,
            partOfSpeech: word.partOfSpeech,
            isKnown: word.isKnown
        )
    }
    var head = part(0, at)
    // Only the head keeps whatever was written in front of the word.
    if let separator = word.separator {
        head.separator = separator
    }
    return (head, part(at, characters.count))
}

/// Join a word and every word after it into one.
func joinAll(_ head: DecodedWord, _ rest: [DecodedWord]) -> DecodedWord {
    rest.reduce(head, join)
}
