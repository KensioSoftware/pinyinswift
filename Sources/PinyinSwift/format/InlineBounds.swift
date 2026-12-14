// The port of pinyinjs's src/format/inline-bounds.ts.

// Where a stretch of Chinese may start and end inside a run of the characters
// it can hold.

private func isOpener(_ character: String) -> Bool {
    inlinePairs.has(character)
}

/// Whether a stretch may start at this character of a run.
///
/// Han and digits may. An opening mark may only where its closing partner comes
/// later in the run, so that `“零` in `“零 is zero”` leaves the quote outside.
func canStart(_ characters: [String], _ start: Int, _ runEnd: Int) -> Bool {
    let character = characters[js: start] ?? ""
    if isInlineHan(character) || isInlineDigit(character) {
        return true
    }
    guard let closer = inlinePairs[character] else {
        return false
    }
    return characters.jsSlice(start + 1, runEnd).contains(closer)
}

/// Whether a stretch starting at `start` may end with the character at `at`.
///
/// Anything but a decimal point or an opening mark may, and a closing mark only
/// where it closes an opening partner left open earlier in the stretch. A curly
/// apostrophe after hanzi, as in `零’s`, is English and stays outside, and so is
/// the last `”` of `“银行”北京”`.
func canEnd(_ characters: [String], _ start: Int, _ at: Int) -> Bool {
    let character = characters[js: at] ?? ""
    if character == "." || isOpener(character) {
        return false
    }
    if !inlineClosers.contains(character) {
        return true
    }
    let opener = inlinePairs.entries.first { $0.value == character }?.key
    var open = 0
    for earlier in characters.jsSlice(start, at) {
        if earlier == opener {
            open += 1
        } else if earlier == character && open > 0 {
            open -= 1
        }
    }
    return open > 0
}
