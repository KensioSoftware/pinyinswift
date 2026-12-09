// The port of pinyinjs's src/script/characters.ts.

/// The characters of a text, one per Unicode code point.
///
/// pinyinjs splits with `/./gsu`, which matches one code point at a time, so a
/// character here is a Unicode scalar rather than a Swift `Character`.
func toCharacters(_ text: String) -> [String] {
    text.unicodeScalars.map { String($0) }
}

/// How many code points a text holds.
func characterCount(_ text: String) -> Int {
    text.unicodeScalars.count
}

/// Whether a text is exactly one code point.
func isSingleCharacter(_ text: String) -> Bool {
    characterCount(text) == 1
}
