// The port of pinyinjs's src/orthography/particle-phrases.ts: phrases the
// dictionary holds with 的 or 地 inside them.
//
// The full tier carries phrases with no tag, 慢慢地走 and 坦白地 among them,
// and the decode reads each as one word. GB/T 16159-2012 6.1.9.1 writes the
// structural particles apart from the words either side: `mànmàn de zǒu`,
// `tǎnbái de`.

/// The particles written apart, which are the same in both scripts.
///
/// 得 is left out. A verb, 得 and its complement are one word where the three
/// make a potential form: 吃得消 is `chīdexiāo` and 看得起 `kàndeqǐ`.
private let particles: Set<String> = ["的", "地"]

/// The fewest characters before the particle.
///
/// 有的是, 总的来说 and 似的 open with one character and are words of their
/// own.
private let shortestHead = 2

/// Whether a syllable is the neutral `de` the particles are read with.
private func isParticleReading(_ syllable: Syllable?) -> Bool {
    syllable?.tone == .neutral && syllable?.final == .e
}

/// Where a phrase divides around its particle, or nothing.
private func cutsAround(_ word: DecodedWord, _ dictionary: PinyinDictionary) -> [Int] {
    let characters = toCharacters(word.text)
    if !word.partOfSpeech.isEmpty
        || !word.isKnown
        || word.isProperNoun
        || word.reading.count != characters.count
    {
        return []
    }
    let found = characters.indices.first { index in
        index >= shortestHead
            && particles.contains(characters[index])
            && isParticleReading(word.reading[js: index])
    }
    guard let at = found else {
        return []
    }
    let head = characters.jsSlice(0, at).joined()
    let tail = characters.jsSlice(at + 1).joined()
    if dictionary.lookup(head) == nil || (!tail.isEmpty && dictionary.lookup(tail) == nil) {
        return []
    }
    return tail.isEmpty ? [at] : [at, at + 1]
}

/// 慢慢地走 is `mànmàn de zǒu`.
///
/// Only an untagged phrase is cut, and only where the part before the particle
/// is a word and the part after it, if there is one, is a word too.
let particlePhrases = GroupingRule(
    name: "particle-phrases",
    apply: { words, dictionary, _ in
        words.flatMap { word -> [DecodedWord] in
            let cuts = cutsAround(word, dictionary)
            return cuts.isEmpty ? [word] : divideAt(word, cuts)
        }
    }
)
