// The port of pinyinjs's src/decode/jie-frames.ts.
//
// `jiē` bears fruit and `jié` does nearly everything else. What tells them
// apart is the object, which for `jiē` is fruit.

/// The characters that make a word fruit: 果实, 苹果, 桃儿, 西瓜.
private let jieFruit: Set<String> = [
    "果",
    "桃",
    "瓜",
    "籽",
    "梨",
    "枣",
    "杏",
    "莓",
    "橘",
    "柿",
    "李",
]

/// The complements and aspect that may stand between the 结 and its fruit,
/// taken a character at a time.
private let jieBetween: Set<String> = ["满", "出", "上", "下", "了", "过", "過", "着", "著"]

/// The tags of the words describing the fruit: adjectives, numerals, measure
/// words and 的. The regex `/^(a|b|m|q|u|z|d)/u`.
private func isDescribingTag(_ tag: String) -> Bool {
    guard let first = tag.unicodeScalars.first else {
        return false
    }
    return "abmquzd".unicodeScalars.contains(first)
}

/// How far past the 结 the fruit may be, in words.
private let jieReach = 5

/// Whether the 结 at a position has fruit for its object.
private func isBearingAt(_ context: EdgeContext, _ at: Int) -> Bool {
    var from = at + 1
    for _ in 0..<jieReach {
        let character = context.characters[js: from] ?? ""
        if jieBetween.contains(character) {
            from += 1
            continue
        }
        guard let word = wordStartingAt(context, from) else {
            return false
        }
        let characters = toCharacters(word)
        if characters.contains(where: { jieFruit.contains($0) }) {
            return true
        }
        if !isDescribingTag(tagOf(context, word)) {
            return false
        }
        from += characters.count
    }
    return false
}

/// The characters before it that bind it into a compound reading it
/// otherwise.
private let jieBoundBefore: Set<String> = []

/// The characters after it that bind it into such a compound: 结果.
private let jieBoundAfter = charactersOf("果")

/// 结 read `jiē` where it bears fruit.
let jieFrame = VerbalFrame(
    characters: ["结", "結"],
    reading: syllableOf("jiē"),
    boundBefore: jieBoundBefore,
    boundAfter: jieBoundAfter,
    isVerbalAt: isBearingAt
)
