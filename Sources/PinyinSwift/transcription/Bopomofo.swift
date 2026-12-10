// The port of pinyinjs's src/transcription/bopomofo.ts.
//
// Bopomofo (注音符號) writes the underlying initial and final a parsed syllable
// already holds, so the mapping is compositional (an initial symbol, a medial
// symbol and a rhyme symbol) and a bijection over the syllable inventory.

/// Resolve parsed symbols to an underlying final.
///
/// ㄨㄥ is the one context-dependent rhyme. With an initial it is `ong` (中
/// ㄓㄨㄥ) and without one it is `ueng` (翁 ㄨㄥ).
private func bopomofoFinalOf(_ parsed: ParsedBopomofo) -> Final? {
    if parsed.medial == .none && parsed.rhyme == .none {
        return emptyRhymeInitials.contains(parsed.initial) ? .i : nil
    }
    if parsed.medial == .u && parsed.rhyme == .eng {
        return parsed.initial == .zero ? .ueng : .ong
    }
    return bopomofoFinalsByParts["\(parsed.medial.rawValue)|\(parsed.rhyme.rawValue)"]
}

/// Read one parse of a bopomofo string, or `nil` if it does not resolve.
private func readParsedBopomofo(_ text: String, _ hasInitial: Bool) -> Syllable? {
    guard let parsed = parseBopomofoSymbols(text, hasInitial),
        let final = bopomofoFinalOf(parsed)
    else {
        return nil
    }
    return Syllable(initial: parsed.initial, final: final, tone: nil, erhua: parsed.hasErhua)
}

/// Read a bopomofo syllable: ㄐㄧㄡˋ becomes 就 jiù.
///
/// An unmarked syllable is a first tone, because bopomofo marks the first tone
/// by leaving it off. Returns `nil` for anything that is not exactly one
/// well-formed syllable.
public func readBopomofo(_ text: String) -> Syllable? {
    guard let split = splitBopomofoTone(text.jsTrimmed.nfc), !split.written.isEmpty else {
        return nil
    }
    guard
        var read = readParsedBopomofo(split.written, true)
            ?? readParsedBopomofo(split.written, false)
    else {
        return nil
    }
    read.tone = split.tone ?? .first
    return read
}
