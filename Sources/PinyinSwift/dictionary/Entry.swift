// The comparisons from pinyinjs's src/dictionary/entry.ts.

/// Whether two syllables are the same, ignoring `originalTone`.
func isSameSyllable(_ left: Syllable, _ right: Syllable) -> Bool {
    left.initial == right.initial && left.final == right.final && left.tone == right.tone
        && left.erhua == right.erhua
}

/// Whether two readings are the same, syllable by syllable.
func isSameReading(_ left: [Syllable], _ right: [Syllable]) -> Bool {
    left.count == right.count && zip(left, right).allSatisfy { isSameSyllable($0, $1) }
}
