// The port of pinyinjs's src/decode/edge-context.ts: what a rule can ask about
// the words around an edge.

extension EdgeContext {
    /// The run's characters from one position to another, joined.
    func text(_ from: Int, _ to: Int) -> String {
        characters.jsSlice(from, to).joined()
    }
}

/// The longest dictionary word ending at a position, or `nil`.
func wordEndingAt(_ context: EdgeContext, _ at: Int, _ longest: Int = 4) -> String? {
    var length = longest
    while length > 0 {
        defer { length -= 1 }
        let from = at - length
        if from < 0 {
            continue
        }
        let text = context.text(from, at)
        if context.dictionary.lookup(text) != nil {
            return text
        }
    }
    return nil
}

/// Every dictionary word ending at a position, longest first.
func wordsEndingAt(_ context: EdgeContext, _ at: Int, _ longest: Int = 4) -> [String] {
    var held: [String] = []
    var length = longest
    while length > 0 {
        defer { length -= 1 }
        let from = at - length
        if from < 0 {
            continue
        }
        let text = context.text(from, at)
        if context.dictionary.lookup(text) != nil {
            held.append(text)
        }
    }
    return held
}

/// The longest dictionary word starting at a position, or `nil`.
func wordStartingAt(_ context: EdgeContext, _ at: Int, _ longest: Int = 4) -> String? {
    var length = longest
    while length > 0 {
        defer { length -= 1 }
        let text = context.text(at, at + length)
        if !text.isEmpty && context.dictionary.lookup(text) != nil {
            return text
        }
    }
    return nil
}

/// Every dictionary word starting at a position, longest first.
func wordsStartingAt(_ context: EdgeContext, _ at: Int, _ longest: Int = 4) -> [String] {
    var held: [String] = []
    var length = longest
    while length > 0 {
        defer { length -= 1 }
        let text = context.text(at, at + length)
        if !text.isEmpty && context.dictionary.lookup(text) != nil {
            held.append(text)
        }
    }
    return held
}

/// The part of speech the dictionary gives a word, or the empty string.
func tagOf(_ context: EdgeContext, _ word: String?) -> String {
    guard let word else {
        return ""
    }
    return context.dictionary.lookup(word)?.partOfSpeech ?? ""
}

/// Whether a word of more than one character starts at a position.
func startsLongerWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsStartingAt(context, at).contains { characterCount($0) > 1 }
}

/// Whether a word of more than one character ends at a position.
func endsLongerWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsEndingAt(context, at).contains { characterCount($0) > 1 }
}

/// Aspect markers and the complement marker, which only a verb takes.
let aspect: Set<String> = ["了", "过", "過", "着", "著", "得"]

/// The tag prefix jieba gives a particle.
let particleTag = "u"
