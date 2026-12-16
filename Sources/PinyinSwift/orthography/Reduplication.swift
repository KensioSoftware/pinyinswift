// The port of pinyinjs's src/orthography/reduplication.ts.

/// Whether four characters repeat as AABB, with A and B different.
///
/// 干干净净 and 高高兴兴 do; 一一得一 does not, and neither does a 叠字 name
/// like 丁丁 doubled, since A and B have to differ for there to be two halves.
private func isAabb(_ characters: [String]) -> Bool {
    let first = characters[js: 0]
    let second = characters[js: 1]
    let third = characters[js: 2]
    let fourth = characters[js: 3]
    return characters.count == 4
        && isSame(first, second)
        && isSame(third, fourth)
        && !isSame(first, third)
}

/// `===` on two possibly undefined strings, by code unit.
private func isSame(_ left: String?, _ right: String?) -> Bool {
    switch (left, right) {
    case (nil, nil):
        true
    case (let left?, let right?):
        left.isIdentical(to: right)
    default:
        false
    }
}

/// How many words from a position spell an AABB the decode cut apart, or 0.
///
/// Two words of two characters each are left alone. 爸爸妈妈 and 哥哥姐姐 are
/// two words, and nothing separates them from 匆匆忙忙, since 匆匆 and 爸爸 are
/// both in the dictionary. A cut through either half says the halves are no
/// words of their own: 来来往往 arrives as 来, 来 and 往往, and 清清楚楚 as
/// 清, 清楚 and 楚.
private func splitAabbAt(_ words: [DecodedWord], _ at: Int) -> Int {
    var characters: [String] = []
    var end = at
    while end < words.count && characters.count < 4 {
        defer { end += 1 }
        let word = words[end]
        let added = toCharacters(word.text)
        if word.isProperNoun
            || word.reading.count != added.count
            || (end > at && word.separator != nil)
        {
            return 0
        }
        characters += added
        let count = end - at + 1
        let isTwoWords = count == 2 && added.count == 2
        if characters.count == 4 && count > 1 && !isTwoWords {
            return isAabb(characters) ? count : 0
        }
    }
    return 0
}

/// Whether two syllables are spelled alike, whatever their tones.
private func isSameSpelling(_ one: Syllable, _ other: Syllable) -> Bool {
    one.initial == other.initial && one.final == other.final
}

/// The reading an AABB takes from the word it doubles, or its own.
///
/// 漂漂亮亮 doubles 漂亮 `piàoliang` and arrives as 漂, 漂亮 and 亮, the first
/// 漂 read `piāo` as the verb it is alone. GB/T 16159-2012 6.5 prints
/// `piàopiàoliàngliàng`: each half reads as it does in the word, and a
/// syllable the word says without a tone takes back the tone the decode gave
/// that character where it stood alone.
private func readFromBase(_ joined: DecodedWord, _ dictionary: PinyinDictionary) -> DecodedWord {
    let characters = toCharacters(joined.text)
    let base =
        dictionary.lookup((characters[js: 0] ?? "") + (characters[js: 2] ?? ""))?.reading ?? []
    guard let head = base[js: 0], let tail = base[js: 1] else {
        return joined
    }
    let toned =
        tail.tone == .neutral
        ? joined.reading.jsSlice(2).first { isSameSpelling($0, tail) && $0.tone != .neutral }
        : tail
    guard let toned else {
        return joined
    }
    var read = joined
    read.reading = [head, head, toned, toned]
    return read
}

/// Whether the caller asserted one of the four syllables from `offset`.
private func holdsHint(_ hinted: Set<Int>, _ offset: Int) -> Bool {
    (0..<4).contains { hinted.contains(offset + $0) }
}

/// 来来往往 is `láiláiwǎngwǎng`: an AABB reduplication is one word.
///
/// GB/T 16159-2012 5.4 writes 重叠并列 solid, where the 1996 edition wrote a
/// hyphen between the halves. An AABB the dictionary holds decodes as one word
/// and needs nothing. This joins the ones the decode cut through a half, and
/// reads them from the word they double (see ``readFromBase(_:_:)``). An AABB
/// holding a syllable the caller asserted keeps the readings it came with.
let aabbReduplication = GroupingRule(
    name: "aabb-reduplication",
    apply: { words, dictionary, context in
        let hinted = context?.hinted ?? []
        var grouped: [DecodedWord] = []
        var at = 0
        var offset = 0
        while at < words.count {
            let found = splitAabbAt(words, at)
            let count = max(found, 1)
            let taken = words.jsSlice(at, at + count)
            let joined = joinAll(taken[0], taken.jsSlice(1))
            grouped.append(
                found > 0 && !holdsHint(hinted, offset) ? readFromBase(joined, dictionary) : joined)
            offset += toCharacters(joined.text).count
            at += count
        }
        return grouped
    }
)
