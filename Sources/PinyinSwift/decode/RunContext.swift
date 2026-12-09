// The port of pinyinjs's src/decode/run-context.ts.

/// How many Han characters after a number its decode reads on into.
private let readsAhead = 4

/// The hanzi of the last number in a run, or the empty string.
func numeralBefore(_ segments: [NumeralSegment]) -> String {
    segments.last?.hanzi ?? ""
}

/// The hanzi of the first number in a run, or the empty string.
func numeralAfter(_ segments: [NumeralSegment]) -> String {
    segments.first?.hanzi ?? ""
}

/// The numbers either side of a Han run, said in hanzi, for its decode to
/// read on into.
func contextAround(_ runs: [TextRun], _ read: [[NumeralSegment]], _ at: Int) -> DecodeContext {
    let said = numeralAfter(read[js: at + 1] ?? [])
    let following = runs[js: at + 2]
    return DecodeContext(
        before: numeralBefore(read[js: at - 1] ?? []),
        after: said.isEmpty || following?.isHan != true
            ? said
            : said + toCharacters(following!.text).jsSlice(0, readsAhead).joined()
    )
}
