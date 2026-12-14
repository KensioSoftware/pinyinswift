// The port of pinyinjs's src/orthography/counted-ordinal.ts.

/// The prefix of an ordinal, in both scripts.
let ordinalDi = "第"

/// The characters the number after 第 is written with.
let ordinalNumbers: Set<String> = Set(toCharacters("零〇一二三四五六七八九十百千万萬亿億两兩"))

/// Whether characters are all number characters.
func isOrdinalNumber(_ characters: [String]) -> Bool {
    !characters.isEmpty && characters.allSatisfy { ordinalNumbers.contains($0) }
}

/// An ordinal the decode cut through its number, written again.
///
/// 第三百五十六 decodes as 第三, 百五 and 十六. The words from the 第 word to
/// the end of the number are cut again by the number's places: `dì-sānbǎi
/// wǔshíliù`. `nil` where the 第 word is not followed by more of its number,
/// which `ordinalParts` handles.
func countedOrdinalAt(_ words: [DecodedWord], _ at: Int) -> (words: [DecodedWord], consumed: Int)? {
    guard let first = words[js: at] else {
        return nil
    }
    let firstCharacters = toCharacters(first.text)
    let opening = firstCharacters.jsSlice(1)
    if firstCharacters.first != ordinalDi {
        return nil
    }
    var end = at + 1
    while end < words.count {
        let next = words[end]
        if next.separator != nil || !isOrdinalNumber(toCharacters(next.text)) {
            break
        }
        end += 1
    }
    let covered = words.jsSlice(at, end)
    let characters = covered.flatMap { toCharacters($0.text) }
    let reading = covered.flatMap(\.reading)
    let numerals = characters.jsSlice(1)
    guard covered.count > 1,
        opening.isEmpty || isOrdinalNumber(opening),
        reading.count == characters.count,
        let parts = countedParts(numerals),
        let opener = parts.first
    else {
        return nil
    }
    return (
        rewritten(
            covered,
            [
                NumberPart(length: 1, isHyphenated: false),
                NumberPart(length: opener.length, isHyphenated: true),
            ] + parts.jsSlice(1)
        ),
        covered.count
    )
}
