// The port of pinyinjs's src/orthography/divided-name.ts: which proper nouns
// `nameParts` divides at the boundaries CC-CEDICT states.

/// jieba's tags for a person and an organisation.
///
/// `nrfg` is the tag jieba gives some historical figures, 祖冲之 among them.
private let dividedTags: Set<String> = ["nr", "nrfg", "nt"]

/// Whether a proper noun jieba does not list is a personal name, divided after
/// its surname.
///
/// CC-CEDICT lists people jieba lacks, such as 沈括 `[Shen3 Kuo4]`. The one
/// boundary it states has to fall after a listed surname, and the name has to
/// be a person's length: three characters at most, or four after a
/// two-character surname. Untagged entries of four characters with a capital
/// after a surname are events and places more often than people, such as
/// 侯景之乱 and 黄海北道.
private func isUntaggedPersonalName(_ word: DecodedWord, _ boundaries: [Int]) -> Bool {
    let characters = toCharacters(word.text)
    guard word.partOfSpeech.isEmpty, boundaries.count == 1, let boundary = boundaries.first else {
        return false
    }
    return boundary == surnameLengthOf(characters) && characters.count <= boundary + 2
}

/// Whether a proper noun is divided at its boundaries: a person or an
/// organisation jieba tags, or a person CC-CEDICT alone lists.
func isDividedName(_ word: DecodedWord, _ boundaries: [Int]) -> Bool {
    dividedTags.contains(word.partOfSpeech) || isUntaggedPersonalName(word, boundaries)
}
