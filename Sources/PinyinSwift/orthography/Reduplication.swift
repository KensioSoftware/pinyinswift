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

/// 来来往往 is `láiláiwǎngwǎng`: an AABB reduplication is one word.
///
/// GB/T 16159-2012 5.4 writes 重叠并列 solid, where the 1996 edition wrote a
/// hyphen between the halves. An AABB the dictionary holds decodes as one word
/// and needs nothing. This joins the ones the decode cut through a half.
let aabbReduplication = GroupingRule(
    name: "aabb-reduplication",
    apply: { words, _, _ in
        var grouped: [DecodedWord] = []
        var at = 0
        while at < words.count {
            let count = max(splitAabbAt(words, at), 1)
            let taken = words.jsSlice(at, at + count)
            grouped.append(joinAll(taken[0], taken.jsSlice(1)))
            at += count
        }
        return grouped
    }
)
