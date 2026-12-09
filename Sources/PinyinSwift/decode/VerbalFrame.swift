// The port of pinyinjs's src/decode/verbal-frame.ts.

/// A character whose reading changes when it is used as a verb.
struct VerbalFrame: Sendable {
    let characters: Set<String>
    let reading: Syllable
    let boundBefore: Set<String>
    let boundAfter: Set<String>
    let isVerbalAt: @Sendable (EdgeContext, Int) -> Bool
}

/// Whether the character at a position is held by a neighbour that binds it.
func isBoundAt(_ context: EdgeContext, _ at: Int, _ frame: VerbalFrame) -> Bool {
    frame.boundBefore.contains(context.characters[js: at - 1] ?? "")
        || frame.boundAfter.contains(context.characters[js: at + 1] ?? "")
}

/// The characters of a text, as a set.
func charactersOf(_ text: String) -> Set<String> {
    Set(toCharacters(text))
}

/// The syllable a spelling names. Every frame names one.
func syllableOf(_ text: String) -> Syllable {
    guard let syllable = readSyllable(text) else {
        preconditionFailure("\(text) is not a syllable")
    }
    return syllable
}

/// Whether a tagged word of more than one character starts at a position.
func opensTaggedWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsStartingAt(context, at).contains { characterCount($0) > 1 && tagOf(context, $0) != "" }
}

/// Whether a tagged word of more than one character ends at a position.
func closesTaggedWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsEndingAt(context, at).contains { characterCount($0) > 1 && tagOf(context, $0) != "" }
}

/// Whether the character at a position is one of these, standing alone.
func isBareAt(_ context: EdgeContext, _ at: Int, _ characters: Set<String>) -> Bool {
    characters.contains(context.characters[js: at] ?? "") && !opensTaggedWord(context, at)
}

/// Whether the four characters from a position start with any of these words.
func startsWithAny(_ context: EdgeContext, _ at: Int, _ words: [String]) -> Bool {
    let rest = context.text(at, at + 4)
    return words.contains { rest.jsHasPrefix($0) }
}

/// Whether a position is the end of the run.
func isRunEnd(_ context: EdgeContext, _ at: Int) -> Bool {
    at >= context.characters.count
}
