// The port of pinyinjs's src/transcription/bopomofo-reverse.ts.

/// The final each medial and rhyme pair spells, keyed as `medial|rhyme`.
///
/// Built from ``bopomofoFinalParts`` in order, so a later final wins a shared
/// key as it does in pinyinjs's `Map`.
let bopomofoFinalsByParts: [String: Final] = {
    var finals: [String: Final] = [:]
    for parts in bopomofoFinalParts {
        finals["\(parts.medial.rawValue)|\(parts.rhyme.rawValue)"] = parts.final
    }
    return finals
}()

/// The initial each symbol stands for.
let bopomofoInitialsBySymbol: [ExactString: Initial] = Dictionary(
    uniqueKeysWithValues: bopomofoInitialSymbols.map { (ExactString($0.value), $0.key) })

/// The medial each symbol stands for.
let bopomofoMedialsBySymbol: [ExactString: BopomofoMedial] = Dictionary(
    uniqueKeysWithValues: bopomofoMedialSymbols.map { (ExactString($0.value), $0.key) })

/// The rhyme each symbol stands for.
let bopomofoRhymesBySymbol: [ExactString: BopomofoRhyme] = Dictionary(
    uniqueKeysWithValues: bopomofoRhymeSymbols.map { (ExactString($0.value), $0.key) })

/// Whether one character is a bopomofo letter or tone mark.
func isBopomofoSymbol(_ symbol: String) -> Bool {
    let key = ExactString(symbol)
    return bopomofoInitialsBySymbol[key] != nil || bopomofoMedialsBySymbol[key] != nil
        || bopomofoRhymesBySymbol[key] != nil || bopomofoTonesByMark[key] != nil
}

/// Whether a string is written in bopomofo at all.
///
/// Bopomofo has a script of its own, so it is never mistaken for pinyin.
public func isBopomofo(_ text: String) -> Bool {
    let trimmed = text.jsTrimmed
    return !trimmed.isEmpty && toCharacters(trimmed).allSatisfy(isBopomofoSymbol)
}
