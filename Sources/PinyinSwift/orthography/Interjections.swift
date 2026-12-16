// The port of pinyinjs's src/orthography/interjections.ts: the 叹词 that read
// differently from the particle or verb they are written like.

/// The reading each interjection takes, by the mark written after it.
///
/// GB/T 16159-2012 5.1 and 6.1.10 print 啊 `ā` alone and `à` before an
/// exclamation mark, 嗯 `ńg` and 哼 `hng`. The 现代汉语词典 gives 啊 a tone
/// for each use: `á` asks, `à` exclaims and `ā` is said in surprise. The
/// decode reads 啊 as the toneless particle that ends a sentence, 嗯 as `ń`, a
/// second spelling of the same sound, and 哼 as the verb `hēng`, to hum.
///
/// The empty key is the reading before any other mark, and before none.
private let interjectionReadings: [String: [String: String]] = [
    "啊": ["": "ā", "!": "à", "！": "à", "?": "á", "？": "á"],
    "嗯": ["": "ńg"],
    "哼": ["": "hng"],
]

/// Whether a run is an utterance of its own.
///
/// Punctuation or the start of the text has to come before it. The 啊 after a
/// name in Latin letters (Tom啊！) is the particle, and so is one after a
/// number.
private func standsAlone(_ context: GroupingContext?) -> Bool {
    guard let context else {
        return false
    }
    return context.before.isEmpty
        && context.after.isEmpty
        && !isWordCharacter(context.markBefore ?? "")
        && !isWordCharacter(context.markAfter ?? "")
        && context.hinted?.contains(0) != true
}

/// The interjection's reading, taken from the readings the dictionary lists.
private func interjectionOf(
    _ word: DecodedWord, _ dictionary: PinyinDictionary, _ markAfter: String
) -> DecodedWord {
    let readings = interjectionReadings[word.text]
    guard let wanted = readings?[markAfter] ?? readings?[""] else {
        return word
    }
    let reading = dictionary.readingsOf(word.text).first { listed in
        listed.count == 1 && writeSyllable(listed[0]).isIdentical(to: wanted)
    }
    guard let reading else {
        return word
    }
    var read = word
    read.reading = reading
    return read
}

/// 啊！ is `À!` and 哼， `Hng,`: an interjection alone between marks.
///
/// Only a run made of the one character is read this way. Inside a longer run
/// 啊 is the sentence particle (好啊), 哼 the verb (哼着歌) and 嗯 is left as
/// the decode read it. A reading the caller asserted is kept.
let interjections = GroupingRule(
    name: "interjections",
    apply: { words, dictionary, context in
        guard words.count == 1, interjectionReadings[words[0].text] != nil, standsAlone(context)
        else {
            return words
        }
        return [interjectionOf(words[0], dictionary, context?.markAfter ?? "")]
    }
)
