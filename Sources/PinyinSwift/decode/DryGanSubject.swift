// The port of pinyinjs's src/decode/dry-gan-subject.ts.

// The dry 干 whose subject is a wet thing: 衣服还没干, 河都干了.

/// Whether a character is punctuation or the run's end, which is where a
/// sentence about a wet thing stops.
private func endsClause(_ character: String?) -> Bool {
    guard let character else {
        return true
    }
    return character.firstMatch(of: #/\p{Script=Han}/#.matchingSemantics(.unicodeScalar)) == nil
}

/// Whether the text ending at a position spells a word.
func spellsBefore(_ characters: [String], _ at: Int, _ word: String) -> Bool {
    let spelled = toCharacters(word)
    return spelled.enumerated().allSatisfy { offset, character in
        characters[js: at - spelled.count + offset] == character
    }
}

/// Where the subject of a 干 ends, once up to three adverbs in front of it are
/// stepped over.
private func subjectEnd(_ characters: [String], _ at: Int) -> Int {
    var end = at
    for _ in 0..<3 {
        guard let adverb = adverbEndingAt(characters, end) else {
            return end
        }
        end -= toCharacters(adverb).count
    }
    return end
}

/// The adverb ending at a position, longest first, or `nil`.
private func adverbEndingAt(_ characters: [String], _ end: Int) -> String? {
    between.first { spellsBefore(characters, end, $0) }
}

/// 衣服还没干 and 河都干了: a wet thing, then adverbs, then 干 with nothing
/// after it but a particle or a complement.
func isWetThingDrying(_ characters: [String], _ at: Int) -> Bool {
    let after = characters[js: at + 1]
    if !endsClause(after) && !afterWet.contains(after ?? "") {
        return false
    }
    let end = subjectEnd(characters, at)
    for thing in wet {
        if spellsBefore(characters, end, thing) {
            return true
        }
    }
    return false
}
