// The port of pinyinjs's src/decode/date-dot.ts: the 间隔号 inside a date
// written in numerals, as in 一二·九.

/// The marks written between the month and the day.
private let dots: Set<String> = ["·", "‧", "・"]

/// The numerals a month or a day is written in.
private let dateNumerals: Set<String> = Set(toCharacters(digitCharacters) + ["〇", "十"])

/// Whether a run is the dot between the month and the day of a date.
///
/// GB/T 16159-2012 6.1.5 writes the numerals of a date with hyphens between
/// them, 五四 `wǔ-sì` and 一二·九 `yī-èr-jiǔ`, so the dot becomes a hyphen.
/// The characters either side of it have to be Han numerals, as they are in
/// 九·一八事变. The dot of a transliterated name (阿沛·阿旺晋美) stays as it
/// is.
private func isDateDot(_ runs: [TextRun], _ at: Int) -> Bool {
    guard dots.contains(runs[js: at]?.text ?? ""),
        let before = runs[js: at - 1], before.isHan,
        let after = runs[js: at + 1], after.isHan
    else {
        return false
    }
    return dateNumerals.contains(toCharacters(before.text).jsAt(-1) ?? "")
        && dateNumerals.contains(toCharacters(after.text)[js: 0] ?? "")
}

/// The runs with the dot of every date written as a hyphen.
///
/// The hyphen is part of 分词连写, so `isGrouped` false leaves the dots alone.
func hyphenateDates(_ runs: [TextRun], _ isGrouped: Bool) -> [TextRun] {
    guard isGrouped else {
        return runs
    }
    return runs.enumerated().map { at, run in
        isDateDot(runs, at) ? TextRun(text: "-", isHan: run.isHan) : run
    }
}
