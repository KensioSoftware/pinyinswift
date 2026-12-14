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

/// jieba's tags for a place and for a name of some other kind, and the empty
/// tag of an entry only CC-CEDICT lists.
///
/// A two-character word with one of these is left whole. 美德 `[Mei3 De2]` is
/// also `měidé`, virtue, and 黄河 and 青海 need the list in WordList.swift.
/// From three characters up the capitals are the generic of a place (洞庭湖
/// `[Dong4 ting2 Hu2]`), the words of a state or an event (中华人民共和国,
/// 辛亥革命) and the name of a paper (光明日报). A city keeps its one capital:
/// 黑龙江 is `[Hei1 long2 jiang1]`.
private let longerTags: Set<String> = ["ns", "nz", ""]

/// The fewest characters a place or an event has before it is divided.
private let longerLength = 3

/// Whether a proper noun is a personal name, divided after its surname.
func isPersonalName(_ word: DecodedWord, _ boundaries: [Int]) -> Bool {
    word.partOfSpeech == "nr"
        || word.partOfSpeech == "nrfg"
        || isUntaggedPersonalName(word, boundaries)
}

/// Whether a proper noun is divided at its boundaries: a person or an
/// organisation jieba tags, a person CC-CEDICT alone lists, or a place, an
/// event or a title of three characters or more.
func isDividedName(_ word: DecodedWord, _ boundaries: [Int]) -> Bool {
    dividedTags.contains(word.partOfSpeech)
        || isUntaggedPersonalName(word, boundaries)
        || (longerTags.contains(word.partOfSpeech)
            && toCharacters(word.text).count >= longerLength)
}
