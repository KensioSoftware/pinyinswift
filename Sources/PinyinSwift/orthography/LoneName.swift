// The port of pinyinjs's src/orthography/lone-name.ts: the one-character
// proper noun that is only a word.
//
// The dictionary flags characters standing alone as proper nouns because they
// head more names than ordinary words. That says nothing about the character
// met on its own in running text, where 毛 is hair and 云 a cloud far more
// often than either is a surname.

/// The words that say the character after them is a surname: 老, 小 and 姓.
private let surnameLeads: Set<String> = addressPrefixes.union(["姓"])

/// A lone character keeps its capital only where a name is meant.
///
/// The character is a name when the words around it say so: 老, 小 or 姓 in
/// front of it, a title after it, or a name part next to it. A dynasty is named
/// by the word after it. A title or a dynasty word also gives a capital to an
/// unflagged common surname or dynasty, unless a number or demonstrative counts
/// it. A run that is the character and nothing else keeps the capital, and can
/// still gain one from a title across a bracketed gloss.
///
/// Runs before `addressPrefix`, which reads the flag this leaves on the
/// surname.
let loneName = GroupingRule(
    name: "lone-name",
    apply: { words, _, context in
        let before = context?.before ?? []
        let read = before + words + (context?.after ?? [])
        return words.enumerated().map { at, word in
            let named = nameOf(read, at + before.count)
            // A run of one word only gains a capital, from the runs across a
            // gloss (马(mǎ)奶奶). Read alone it has nothing to lose one against.
            guard let named, !(words.count < 2 && !named.isProperNoun) else {
                return word
            }
            return named
        }
    }
)

/// The character at a position with its capital settled, or `nil` where it
/// stays as it is.
private func nameOf(_ words: [DecodedWord], _ at: Int) -> DecodedWord? {
    guard let word = words[js: at], characterCount(word.text) == 1 else {
        return nil
    }
    if word.isProperNoun {
        if isNamedAt(words, at) {
            return nil
        }
        var common = word
        common.isProperNoun = false
        return common
    }
    if isUnflaggedNameAt(words, at) {
        var proper = word
        proper.isProperNoun = true
        return proper
    }
    return nil
}

/// Whether an unflagged character is a surname before a title, or a dynasty.
private func isUnflaggedNameAt(_ words: [DecodedWord], _ at: Int) -> Bool {
    guard let word = words[js: at], !isCountedAt(words, at) else {
        return false
    }
    return (unflaggedSurnames.contains(word.text) && isTitledAt(words, at))
        || isDynastyAt(words, at)
}

/// Whether the words around a lone character mark it a name.
private func isNamedAt(_ words: [DecodedWord], _ at: Int) -> Bool {
    let before = words[js: at - 1]
    let after = words[js: at + 1]
    return (before.map { surnameLeads.contains($0.text) || isNamePart($0) } ?? false)
        || (after.map { isNamePart($0) } ?? false)
        || isTitledAt(words, at)
        || (!isCountedAt(words, at) && isDynastyAt(words, at))
}

/// Whether a title follows the surname at a position.
///
/// Directly (王先生), across the two words a title can decode as (王小二), or
/// after a one-character given name (李民先生). A kinship term does not make a
/// name of a story's animal, since 熊妈妈 and 熊妈 are a mother bear.
private func isTitledAt(_ words: [DecodedWord], _ at: Int) -> Bool {
    guard let surname = words[js: at], let after = words[js: at + 1] else {
        return false
    }
    let title = [after.text, after.text + (words[js: at + 2]?.text ?? "")].first { text in
        surnameTitles.contains(text)
    }
    if let title {
        return !isStoryParent(surname.text, title)
    }
    return (!isStoryParent(surname.text, after.text) && isShortTitle(after, words[js: at + 2]))
        || isTitledGivenName(words.jsSlice(at + 1, at + 3))
}

/// Whether the word after a surname is a one-character title that ends the
/// name.
///
/// 吴老 and 张妈. The word after the title must not be a lone noun or verb
/// that the title could be describing instead, since 王老人 is no Mr Wang.
private func isShortTitle(_ title: DecodedWord, _ following: DecodedWord?) -> Bool {
    shortTitles.contains(title.text)
        && (following == nil
            || characterCount(following!.text) > 1
            || isFunctionTag(following!.partOfSpeech))
}

/// jieba's tags for the particles, adverbs and the like that can follow a
/// finished name: pinyinjs's `/^[cpdury]/u`.
private func isFunctionTag(_ tag: String) -> Bool {
    guard let first = tag.unicodeScalars.first else {
        return false
    }
    return "cpdury".unicodeScalars.contains(first)
}

/// jieba's tags for a name, and for a character it only knows inside one:
/// pinyinjs's `/^(?:n[rsz]|x$)/u`, a tag starting `nr`, `ns` or `nz`, or
/// exactly `x`.
private func isNamePartTag(_ tag: String) -> Bool {
    let scalars = Array(tag.unicodeScalars)
    if scalars.count >= 2, scalars[0] == "n", ["r", "s", "z"].contains(scalars[1]) {
        return true
    }
    return scalars == ["x"]
}

/// Whether a word next to the character says a name runs through it.
///
/// A proper noun does (李华). So does a lone character jieba knows only as part
/// of a name: 吉姆 decodes as 吉 and 姆.
private func isNamePart(_ word: DecodedWord) -> Bool {
    word.isProperNoun
        || (characterCount(word.text) == 1 && isNamePartTag(word.partOfSpeech))
}

/// Whether the words after a surname are a one-character given name and a
/// title, as in 李民先生.
private func isTitledGivenName(_ following: [DecodedWord]) -> Bool {
    guard let given = following[js: 0], let title = following[js: 1] else {
        return false
    }
    return characterCount(given.text) == 1 && surnameTitles.contains(title.text)
}
