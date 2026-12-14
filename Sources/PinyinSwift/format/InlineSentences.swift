// The port of pinyinjs's src/format/inline-sentences.ts.

// Cutting a stretch of Chinese into sentences, and finding the part of one to
// read.

/// Cut a stretch after each sentence it holds, keeping closing marks with the
/// sentence they close.
///
/// `我要去北京。你呢？` is two sentences and gets two readings. A piece with no
/// Han in it is nothing to read on its own, so `你好！！` stays whole and the
/// `1。` of `银行。1。北京` stays with `银行。`.
func sentencesOf(_ stretch: String) -> [String] {
    var sentences: [String] = []
    var held = ""
    for piece in piecesOf(stretch) {
        if isInlineHan(piece) {
            sentences.append(held + piece)
            held = ""
        } else if sentences.isEmpty {
            held += piece
        } else {
            sentences[sentences.count - 1] += piece
        }
    }
    return sentences
}

/// Cut a stretch after each sentence-ending mark and the closing marks after it.
private func piecesOf(_ stretch: String) -> [String] {
    var pieces: [String] = []
    var current = ""
    var isEnded = false
    for character in toCharacters(stretch) {
        if isEnded && !isSentenceEnd(character) && !inlineClosers.contains(character) {
            pieces.append(current)
            current = ""
            isEnded = false
        }
        current += character
        isEnded = isEnded || isSentenceEnd(character)
    }
    pieces.append(current)
    return pieces
}

/// The part of a stretch to read: the whole of it, or what is inside the pair
/// of marks that wraps it.
///
/// `“零”` in an English sentence reads `líng` rather than `“líng”`. A stretch
/// that is more than the one pair, such as `他说：“你好。”` or `“你”和“我”`,
/// is read whole.
func readablePart(_ stretch: String) -> String {
    let characters = toCharacters(stretch)
    let first = characters.first ?? ""
    let last = characters.last ?? ""
    let inside = characters.jsSlice(1, -1)
    if !inside.isEmpty
        && inlinePairs[first] == last
        && !inside.contains(first)
        && !inside.contains(last)
    {
        return inside.joined()
    }
    return stretch
}
