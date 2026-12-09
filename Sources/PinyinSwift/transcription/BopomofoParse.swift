// The port of pinyinjs's src/transcription/bopomofo-parse.ts.

/// A syllable's symbols, taken off the front of the string in order.
struct ParsedBopomofo: Sendable {
    let initial: Initial
    let medial: BopomofoMedial
    let rhyme: BopomofoRhyme
    let hasErhua: Bool
}

/// The tone a mark of one UTF-16 slice of `text` stands for.
private func bopomofoTone(_ text: String) -> Tone? {
    bopomofoTonesByMark[ExactString(text)]
}

/// Take the tone mark off, wherever it was written.
///
/// The neutral dot belongs at the front and the other four at the back, in
/// front of a 儿化 ㄦ where there is one. A mark after the ㄦ is read too. A
/// mark at each end is rejected.
func splitBopomofoTone(_ text: String) -> (written: String, tone: Tone?)? {
    let count = text.utf16.count
    if let leading = bopomofoTone(text.utf16Slice(0, 1)) {
        let rest = text.utf16Slice(1)
        let restCount = rest.utf16.count
        return bopomofoTone(rest.utf16Slice(max(restCount - 1, 0))) != nil
            ? nil : (rest, leading)
    }
    if let trailing = bopomofoTone(text.utf16Slice(max(count - 1, 0))) {
        return (text.utf16Slice(0, max(count - 1, 0)), trailing)
    }
    if text.jsHasSuffix(bopomofoErhuaSymbol) {
        if let marked = bopomofoTone(text.utf16Slice(max(count - 2, 0), max(count - 1, 0))) {
            return (text.utf16Slice(0, max(count - 2, 0)) + bopomofoErhuaSymbol, marked)
        }
    }
    return (text, nil)
}

/// Read the symbols of one syllable, in the order bopomofo writes them.
///
/// `hasInitial` false is the second pass that recovers the syllabic nasals:
/// ㄇ alone parses as an m initial with nothing after it, and has to be
/// retried as a rhyme standing alone.
func parseBopomofoSymbols(_ text: String, _ hasInitial: Bool) -> ParsedBopomofo? {
    let symbols = toCharacters(text)
    var at = 0
    func symbol(_ index: Int) -> ExactString {
        ExactString(symbols[js: index] ?? "")
    }

    let initial = hasInitial ? bopomofoInitialsBySymbol[symbol(at)] : nil
    if initial != nil {
        at += 1
    }
    let medial = bopomofoMedialsBySymbol[symbol(at)]
    if medial != nil {
        at += 1
    }
    // ㄦ is the 儿化 suffix everywhere except at the very front of a syllable,
    // where it is the rhyme of 儿 ér itself.
    let isSuffix = at > 0 && symbol(at) == ExactString(bopomofoErhuaSymbol)
    let rhyme = isSuffix ? nil : bopomofoRhymesBySymbol[symbol(at)]
    if rhyme != nil {
        at += 1
    }
    let hasErhua = at > 0 && symbol(at) == ExactString(bopomofoErhuaSymbol)
    if hasErhua {
        at += 1
    }

    guard at == symbols.count else {
        return nil
    }
    return ParsedBopomofo(
        initial: initial ?? .zero, medial: medial ?? .none, rhyme: rhyme ?? .none,
        hasErhua: hasErhua)
}
