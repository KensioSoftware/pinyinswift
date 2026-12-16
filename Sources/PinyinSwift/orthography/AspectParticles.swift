// The port of pinyinjs's src/orthography/aspect-particles.ts: the aspect
// particles 了, 着 and 过, which attach to the verb in front.

/// jieba's tag for the experiential 过.
private let experientialTag = "ug"

/// The durative particle in both scripts.
private let durativeText: Set<String> = ["着", "著"]

/// Whether a word is the durative particle: 着 or 著 read toneless `zhe`.
///
/// jieba tags 着 `uz` and the 繁體 著 `n`, after 著 `zhù` *a written work*. The
/// reading decides it, since the 着 of 睡不着 is `zháo` under the same tag.
private func isDurative(_ word: DecodedWord) -> Bool {
    durativeText.contains(word.text) && isToneless(word, .zh, .e)
}

/// Whether a particle attaches to the word in front of it.
///
/// 着 and 了 attach to any host. The decode reads 过 toneless after a word it
/// knows for a verb, and that 过 attaches to any host as well. A 过 read `guò`
/// is the verb unless the word in front is tagged one: 路过北京 is `lùguò
/// Běijīng`.
///
/// A 着 before 了 is the verb `zháo` (着了迷, 着了火) whatever the decode read,
/// and stays apart.
private func attachesTo(_ word: DecodedWord, _ head: DecodedWord, _ next: DecodedWord?) -> Bool {
    if isDurative(word) {
        return isHost(head) && !(next.map(isLe) ?? false)
    }
    if isLe(word) {
        return next == nil ? isTaggedHost(head) : isHost(head)
    }
    if word.partOfSpeech != experientialTag {
        return false
    }
    return isToneless(word, .g, .uo) ? isHost(head) : isTaggedVerbal(head)
}

/// 得 in front of 了 is the verb `dé`: 得了重感冒 is `déle zhòng gǎnmào`.
///
/// The decode reads a lone 得 as the toneless particle. A reading the caller
/// asserted is kept.
private func asHost(_ head: DecodedWord, _ word: DecodedWord, _ isHinted: Bool) -> DecodedWord {
    if head.text != "得" || !isToneless(head, .d, .e) || !isLe(word) || isHinted {
        return head
    }
    var verb = head
    verb.reading = head.reading.map { syllable in
        var rising = syllable
        rising.tone = .second
        return rising
    }
    return verb
}

/// 了, 着 and 过 attach to the word in front of them, except a 了 that closes
/// a clause: 他看了三本书 is `Tā kànle sān běn shū`, and 我了解了。 is `Wǒ
/// liǎojiě le.`
let aspectParticles = GroupingRule(
    name: "aspect-particles",
    apply: { words, _, context in
        let closing = closingLeIn(words, context?.endsClause == true)
        let hinted = context?.hinted ?? []
        var grouped: [DecodedWord] = []
        var offset = 0
        var headStart = 0
        for (at, word) in words.enumerated() {
            let start = offset
            offset += characterCount(word.text)
            if let head = grouped.last, at != closing,
                attachesTo(word, head, words[js: at + 1])
            {
                grouped[grouped.count - 1] = join(
                    asHost(head, word, hinted.contains(headStart)), word)
                continue
            }
            grouped.append(word)
            headStart = start
        }
        return grouped
    }
)
