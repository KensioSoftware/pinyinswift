// The port of pinyinjs's src/orthography/word-grouping.ts: the grouping rules
// that work from a list of words rather than from a tag.
//
// pinyinjs re-exports ADDRESS_PREFIX and COUNTED_UNIT from here; in Swift they
// are module-wide already (AddressGrouping.swift).

/// A decoded word and the character offset it starts at.
private struct Span {
    let at: Int
    let word: DecodedWord
}

/// The character span each decoded word covers, in order.
private func spansOf(_ words: [DecodedWord]) -> [Span] {
    var at = 0
    return words.map { word in
        let span = Span(at: at, word: word)
        at += toCharacters(word.text).count
        return span
    }
}

/// Rewrite the words covering a span into the parts the standard writes.
///
/// The readings are redistributed by character count, so this only applies
/// where every covered word reads one syllable per character.
private func respace(_ covered: [DecodedWord], _ parts: [String]) -> [DecodedWord]? {
    let reading = covered.flatMap { $0.reading }
    let characters = covered.flatMap { toCharacters($0.text) }
    if reading.count != characters.count {
        return nil
    }
    guard let head = covered[js: 0] else {
        return nil
    }

    var at = 0
    return parts.map { part in
        let length = toCharacters(part).count
        let written = DecodedWord(
            text: part,
            reading: reading.jsSlice(at, at + length),
            isProperNoun: head.isProperNoun,
            partOfSpeech: head.partOfSpeech,
            isKnown: head.isKnown
        )
        at += length
        return written
    }
}

/// The longest listed form starting at a word, with how many words after the
/// first it consumed.
private func longestListedFrom(
    _ spans: [Span],
    _ index: Int
) -> (written: [DecodedWord], consumed: Int)? {
    var end = spans.count
    while end > index {
        defer { end -= 1 }
        let covered = spans.jsSlice(index, end).map(\.word)
        let text = covered.map(\.text).joined()
        if characterCount(text) <= longestSpacedWord {
            let parts = spacedWordForms[text]
            let written = parts.flatMap { respace(covered, $0) }
            if let written {
                return (written, end - index - 1)
            }
        }
    }
    return nil
}

/// Write the words GB/T 16159 spaces in a way no rule reaches.
///
/// Matches longest-first at each word boundary, and only where the entry ends
/// on a word boundary too.
let spacedWordList = GroupingRule(
    name: "spaced-word-list",
    apply: { words, _, _ in
        let spans = spansOf(words)
        var grouped: [DecodedWord] = []

        var index = 0
        while index < spans.count {
            defer { index += 1 }
            guard let start = spans[js: index] else {
                continue
            }
            let matched = longestListedFrom(spans, index)
            grouped.append(contentsOf: matched?.written ?? [start.word])
            index += matched?.consumed ?? 0
        }

        return grouped
    }
)

private let dividedTags: Set<String> = ["nr", "nt"]

/// The parts of a proper name are written apart: 齐白石 is `Qí Báishí`.
///
/// GB/T 16159 5.1. The boundaries are CC-CEDICT's own capitalisation, and every
/// stated boundary is cut. A person or organisation tag is still required.
let nameParts = GroupingRule(
    name: "name-parts",
    apply: { words, dictionary, _ in
        words.flatMap { word -> [DecodedWord] in
            let boundaries = dictionary.lookup(word.text)?.nameBoundaries ?? []
            if boundaries.isEmpty || !word.isProperNoun {
                return [word]
            }
            if !dividedTags.contains(word.partOfSpeech) {
                return [word]
            }
            let parts = divideAt(word, boundaries)
            // Every part is a proper noun in its own right, so each takes a
            // capital: `Qí Báishí`, `Běijīng Dàxué`.
            return parts.map { part in
                var proper = part
                proper.isProperNoun = true
                return proper
            }
        }
    }
)
