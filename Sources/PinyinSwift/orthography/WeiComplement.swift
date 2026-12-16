// The port of pinyinjs's src/orthography/wei-complement.ts: 为 as the
// complement of a verb, read `wéi`.

/// The verbs 为 follows as a complement, read `wéi`: 选为 *elect as*, 化为
/// *turn into*.
let becomingVerbs: Set<String> = Set(
    toCharacters(
        "选選化评評定改升译譯封转轉誉譽贬貶列视視称稱变變分立判命尊拜推聘降并併合划劃折写寫读讀"
    )
)

let becomingWei: Set<String> = Set(toCharacters("为為"))

/// The complement as it is read: 为 after a verb is `wéi`. A reading the
/// caller asserted is kept.
func asComplement(_ word: DecodedWord, _ isHinted: Bool) -> DecodedWord {
    guard becomingWei.contains(word.text), !isHinted else {
        return word
    }
    var complement = word
    complement.reading = word.reading.map { syllable in
        var rising = syllable
        rising.tone = .second
        return rising
    }
    return complement
}

/// Whether a 为 completes a longer verb, and stays a word of its own.
///
/// 改写为 is `gǎixiě wéi`: the verb has two syllables, so the two are written
/// apart (6.1.2.4), and the 为 is the same complement 写为 has. The verb has
/// to be tagged one and end in a character from the list of verbs that take
/// 为.
func completesLongVerb(_ word: DecodedWord, _ verb: DecodedWord) -> Bool {
    let characters = toCharacters(verb.text)
    return becomingWei.contains(word.text)
        && word.reading.count == 1
        && characters.count > 1
        && verb.partOfSpeech == "v"
        && becomingVerbs.contains(characters.jsAt(-1) ?? "")
}
