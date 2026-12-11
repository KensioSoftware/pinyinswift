// The port of pinyinjs's src/orthography/titled-name.ts: a personal name the
// dictionary lacks, marked by the title after it.
//
// A name the dictionary lacks decodes a character at a time. 李民先生 is 李,
// 民 and 先生, and the given name took no capital: `Lǐ mín xiānsheng`. A title
// after a surname and one or two loose characters is the one place in running
// text that says a given name is there.

/// Characters that are far likelier to spell out a foreign name than to be a
/// Chinese given name.
///
/// 伍德太太 is Mrs Wood and 韦斯特先生 Mr West, and each opens with a character
/// that is also a surname.
private let transliterationCharacters: Set<String> = Set(
    toCharacters("斯尔爾德特克勒森娜莎妮丝姆普茨兹基卡索拉尼迪菲奥赫贝蒂希瑪玛士塞格")
)

/// The titles that do not mark a given name before them.
private let unnamedTitles: Set<String> = ["某", "氏", "将军", "將軍", "同志"]

/// Characters that are not a one-character given name before a title.
///
/// 是 joins a name to a title as a verb (何塞是同学), and 小, 大, 老 and 中
/// make a school or a rank with what follows (高小校长).
private let notGiven: Set<String> = Set(toCharacters("是小大老中"))

/// The first letters of jieba's tags for the words that cannot be part of a
/// given name: conjunctions, prepositions, adverbs, particles, pronouns,
/// numerals, measure words and the like.
private let functionTagStarts: Set<Unicode.Scalar> = Set("cpdurmqyefot".unicodeScalars)

/// The titles a given name can stand before.
///
/// Not a kinship term, since 熊妈妈 is a mother bear. Not 某 or 氏, which
/// stand in for a given name. And not the titles that follow a rank or a body
/// of people as often as a name: 宁朔将军 is a rank and 全党同志 the whole
/// party's members.
private func isGivenNameTitle(_ word: DecodedWord?) -> Bool {
    guard let word else {
        return false
    }
    return surnameTitles.contains(word.text)
        && !familyTitles.contains(word.text)
        && !unnamedTitles.contains(word.text)
}

/// Whether a word could be one character of a given name.
///
/// A single character that the dictionary does not flag as a name of its own,
/// that is not a common surname, not a function word, and not a character of a
/// foreign name.
private func isGivenCharacter(_ word: DecodedWord?) -> Bool {
    guard let word else {
        return false
    }
    let isFunctionWord =
        word.partOfSpeech.unicodeScalars.first.map(functionTagStarts.contains) ?? false
    return characterCount(word.text) == 1
        && word.reading.count == 1
        && !word.isProperNoun
        && !unflaggedSurnames.contains(word.text)
        && !isFunctionWord
        && !transliterationCharacters.contains(word.text)
        && word.text != "是"
}

/// Whether a word is a surname that a given name can follow.
///
/// One the dictionary flags as a name, one of the common surnames it leaves
/// unflagged, or 何, which is left off that list as the pronoun *what*.
private func isSurname(_ word: DecodedWord?) -> Bool {
    guard let word else {
        return false
    }
    return surnames.contains(word.text)
        && (word.isProperNoun || unflaggedSurnames.contains(word.text) || word.text == "何")
}

/// How many words of given name stand between the surname at a position and a
/// title, or 0 where the words there are not a titled name.
private func givenLengthAt(_ words: [DecodedWord], _ at: Int) -> Int {
    if !isSurname(words[js: at]) || isCountedAt(words, at) {
        return 0
    }
    if isGivenCharacter(words[js: at + 1])
        && !notGiven.contains(words[js: at + 1]?.text ?? "")
        && isGivenNameTitle(words[js: at + 2])
    {
        return 1
    }
    return isGivenCharacter(words[js: at + 1])
        && isGivenCharacter(words[js: at + 2])
        && isGivenNameTitle(words[js: at + 3])
        ? 2
        : 0
}

/// Characters written as one given name.
private func givenName(_ words: [DecodedWord]) -> DecodedWord {
    DecodedWord(
        text: words.map(\.text).joined(),
        reading: words.flatMap(\.reading),
        isProperNoun: true,
        partOfSpeech: "nr",
        isKnown: false
    )
}

/// 李民先生 is `Lǐ Mín xiānsheng` and 王小明同学 `Wáng Xiǎomíng tóngxué`.
///
/// A surname, one or two single characters, then a title. The surname and the
/// given name each take a capital, and a given name of two characters is joined
/// into one word. Runs before `loneName`, which then keeps the surname's
/// capital because a name part stands next to it.
let titledName = GroupingRule(
    name: "titled-name",
    apply: { words, _, _ in
        var named: [DecodedWord] = []
        var at = 0
        while at < words.count {
            let word = words[at]
            let length = givenLengthAt(words, at)
            if length == 0 {
                named.append(word)
                at += 1
                continue
            }
            var surname = word
            surname.isProperNoun = true
            named.append(surname)
            named.append(givenName(Array(words[(at + 1)..<(at + 1 + length)])))
            at += 1 + length
        }
        return named
    }
)
