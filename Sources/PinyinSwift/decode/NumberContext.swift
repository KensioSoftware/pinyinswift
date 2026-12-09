// The port of pinyinjs's src/decode/number-context.ts.

/// What surrounds one number in a run, for its sandhi.
func surroundingsOf(_ context: RunContext, _ index: Int, _ count: Int) -> NumeralSurroundings {
    let isFirst = index == 0
    let isLast = index == count - 1
    var preceding: NumeralPreceding?
    if isFirst, let before = context.before, let syllable = before.syllable,
        !before.character.isEmpty
    {
        preceding = NumeralPreceding(character: before.character, syllable: syllable)
    }
    return NumeralSurroundings(
        preceding: preceding,
        followingCharacter: isLast && !context.after.character.isEmpty
            ? context.after.character : nil
    )
}

private let monthWords: Set<String> = ["月", "月份"]

/// Whether the last number of a run is the month a following 月 names.
func isMonthNumber(_ last: NumeralSegment?, _ context: RunContext) -> Bool {
    monthWords.contains(context.after.word ?? "") && last?.reading != nil && last?.style != .digits
}
