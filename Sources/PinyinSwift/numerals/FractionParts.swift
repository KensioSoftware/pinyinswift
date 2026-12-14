// The port of pinyinjs's src/numerals/fraction-parts.ts: the words a fraction
// or a decimal written in 汉字 divides into.
//
// GB/T 16159-2012 6.1.5 writes 二分之一 as `èr fēn zhī yī` and 三点一四 as
// `sān diǎn yī sì`.

/// The characters a number is written with, 几 included.
private let phraseNumerals: Set<String> = quantityCharacters.union(["几", "幾"])

/// The digits read out after 点.
private let pointDigits: Set<String> = Set(toCharacters(digitCharacters) + ["〇"])

private let points: Set<String> = ["点", "點"]
private let fractionMarks = ["分", "之"]
private let wholeAnd = "又"

/// The characters a fraction or a decimal is written with.
let phraseCharacters: Set<String> = phraseNumerals.union(points).union(fractionMarks).union([
    wholeAnd
])

/// Whether characters are all numerals, and at least one.
func isNumeralPhrase(_ characters: [String]) -> Bool {
    !characters.isEmpty && characters.allSatisfy { phraseNumerals.contains($0) }
}

/// The words of a number: a counted number cut by its places, anything else
/// left as one word.
private func numberParts(_ numerals: [String]) -> [NumberPart] {
    countedParts(numerals) ?? [NumberPart(length: numerals.count, isHyphenated: false)]
}

private let single = NumberPart(length: 1, isHyphenated: false)

/// The words of a fraction, or nil where the characters are not one.
///
/// 四分之三 is four words, and 五又四分之三 has the whole number and 又 in
/// front.
func fractionParts(_ characters: [String]) -> [NumberPart]? {
    let andAt = characters.firstIndex(of: wholeAnd)
    let whole = andAt.map { characters.jsSlice(0, $0) } ?? []
    let fraction = characters.jsSlice((andAt ?? -1) + 1)
    let found = fraction.indices.first { index in
        fraction[index] == fractionMarks[0] && fraction[js: index + 1] == fractionMarks[1]
    }
    guard let at = found else {
        return nil
    }
    let denominator = fraction.jsSlice(0, at)
    let numerator = fraction.jsSlice(at + 2)
    if !isNumeralPhrase(denominator) || !isNumeralPhrase(numerator)
        || (andAt != nil && !isNumeralPhrase(whole))
    {
        return nil
    }
    return (andAt == nil ? [] : numberParts(whole) + [single])
        + numberParts(denominator)
        + [single, single]
        + numberParts(numerator)
}

/// The words of a decimal, or nil where the characters are not one.
///
/// Only digits follow the point, so 三点十分 and 两点半 are times and are left
/// alone.
func decimalParts(_ characters: [String]) -> [NumberPart]? {
    guard let at = characters.firstIndex(where: { points.contains($0) }) else {
        return nil
    }
    let whole = characters.jsSlice(0, at)
    let digits = characters.jsSlice(at + 1)
    if !isNumeralPhrase(whole) || digits.isEmpty || !digits.allSatisfy({ pointDigits.contains($0) })
    {
        return nil
    }
    return numberParts(whole) + [single] + digits.map { _ in single }
}
