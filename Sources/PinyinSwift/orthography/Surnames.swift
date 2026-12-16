// The port of pinyinjs's src/orthography/surnames.ts: surname characters the
// dictionary does not flag, and the dynasties.

/// Common surnames whose character stands alone as an ordinary word.
///
/// 马 is a horse and 严 strict, so the dictionary does not flag either
/// character as a name of its own. Before a title they are still surnames:
/// 马奶奶 is Grandma Ma. Drawn from the first hundred surnames in 百家姓 that
/// the dictionary leaves unflagged, in both scripts, less those that are also a
/// preposition, a verb or an adverb a title can follow, and 龙.
let unflaggedSurnames: Set<String> = Set(
    toCharacters("张刘黄周孙马高林罗唐许韩肖田董苏钟谭范金石夏白雷史陶严武汤程方張劉黃孫馬羅許韓蕭蘇鍾譚嚴湯")
)

/// The dynasties, by the character that names each.
///
/// 宋本 is a Song edition and 明本 a Ming one: before `dynastyWords` each is
/// the dynasty and takes a capital.
let dynasties: Set<String> = Set(toCharacters("夏商周秦汉漢晋晉隋唐宋元明清"))

/// The words that say the character before them is a dynasty: an edition
/// (宋本), the dynasty itself (宋朝) and its period (宋代).
let dynastyWords: Set<String> = ["本", "朝", "代"]

/// The words that count or point at the character after them.
///
/// 两张老师的照片 is two photos and 这周本 is this week.
let countingWords: Set<String> = Set(toCharacters("这那哪每几這幾"))

/// Whether a number or a demonstrative counts the character.
func isCountedAt(_ words: [DecodedWord], _ at: Int) -> Bool {
    guard let before = words[js: at - 1] else {
        return false
    }
    return countingWords.contains(before.text)
        || toCharacters(before.text).allSatisfy { quantityCharacters.contains($0) }
}

/// The one-character kinship titles a surname can take, 张妈 among them.
private let familyShortTitles: Set<String> = ["妈", "媽"]

/// Whether a title after a surname is a kinship term for a story's animal, as
/// in 熊妈妈 and 熊妈, the mother bear. That makes no name of the animal.
func isStoryParent(_ surname: String, _ title: String) -> Bool {
    storyAnimals.contains(surname)
        && (familyTitles.contains(title) || familyShortTitles.contains(title))
}

/// Whether the character is a dynasty, named by the word after it.
func isDynastyAt(_ words: [DecodedWord], _ at: Int) -> Bool {
    guard let word = words[js: at], let after = words[js: at + 1] else {
        return false
    }
    return dynasties.contains(word.text) && dynastyWords.contains(after.text)
}
