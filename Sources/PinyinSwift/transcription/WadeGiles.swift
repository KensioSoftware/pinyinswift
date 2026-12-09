// The port of pinyinjs's src/transcription/wade-giles.ts.

/// The longest a Wade-Giles head can be, in UTF-16 code units: the longest
/// spelling, plus the 儿化 suffix and a tone digit.
private let longestSpelling =
    (wadeGilesIndex.exact.keys.map { $0.text.utf16.count }.max() ?? 0) + 1
    + wadeGilesErhuaSuffix.utf16.count

/// The syllables Wade-Giles writes with no vowel in them at all: the syllabic
/// nasals.
///
/// A piece of a longer run is never one of them. Barring them from a split
/// stops `shu` + `ng` handing back `shung`, which is no syllable of Mandarin.
private let syllabicNasals: Set<ExactString> = Set(
    wadeGilesIndex.loose.keys.filter { key in
        !key.text.unicodeScalars.contains { "aeiouêŭü".unicodeScalars.contains($0) }
    }
)

/// Whether a normalised run reads as exactly one Wade-Giles syllable, asked
/// of the loose reader.
private func isOneSyllable(_ run: String, _ memo: inout [ExactString: Bool]) -> Bool {
    if let found = memo[ExactString(run)] {
        return found
    }
    let isReads = !readWadeGilesLoosely(run).isEmpty
    memo[ExactString(run)] = isReads
    return isReads
}

/// Split a run of Wade-Giles with no hyphens in it, longest-first, memoised on
/// the suffix.
private func segmentWadeGiles(
    _ run: String,
    _ reads: inout [ExactString: Bool],
    _ memo: inout [ExactString: [String]?]
) -> [String]? {
    if run.isEmpty {
        return []
    }
    if let found = memo[ExactString(run)] {
        return found
    }
    memo[ExactString(run)] = .some(nil)
    let count = run.utf16.count
    var length = min(longestSpelling, count)
    while length > 0 {
        defer { length -= 1 }
        let head = run.utf16Slice(0, length)
        if !isOneSyllable(head, &reads) || syllabicNasals.contains(ExactString(head)) {
            continue
        }
        if let rest = segmentWadeGiles(run.utf16Slice(length), &reads, &memo) {
            let split = [head] + rest
            memo[ExactString(run)] = .some(split)
            return split
        }
    }
    return nil
}

/// Split written Wade-Giles into syllables: `maotsetung` becomes three.
///
/// A hyphen is honoured where it is there. Longest-first, as `splitSyllables`
/// is for pinyin. `nil` for a run that does not split into Wade-Giles at all,
/// which includes the Postal Romanisation of `Chungking` and `Tsingtao`.
func splitWadeGiles(_ text: String) -> [String]? {
    let run = normaliseWadeGiles(text)
    if run.isEmpty {
        return nil
    }
    var reads: [ExactString: Bool] = [:]

    // One syllable is one syllable, which lets the syllabic nasals be read on
    // their own.
    if isOneSyllable(run, &reads) {
        return [run]
    }

    var memo: [ExactString: [String]?] = [:]

    // A hyphen is a boundary except in `-êrh`, which is part of a spelling, so
    // the segmenter is given the hyphens first.
    if let split = segmentWadeGiles(run, &reads, &memo) {
        return split
    }
    // Nothing read across the hyphens, so treat every one as a boundary.
    let parts = run.unicodeScalars.split(separator: "-").map { String($0) }
    if parts.count < 2 {
        return nil
    }
    var segments: [[String]] = []
    for part in parts {
        guard let segment = segmentWadeGiles(part, &reads, &memo) else {
            return nil
        }
        segments.append(segment)
    }
    return segments.flatMap { $0 }
}

/// Read a whole Wade-Giles word, splitting it first: `lishihchen` is 李時珍.
///
/// Takes the first candidate for each syllable. `nil` where the run does not
/// split.
func readWadeGilesWord(_ text: String) -> [Syllable]? {
    guard let split = splitWadeGiles(text) else {
        return nil
    }
    let syllables = split.compactMap { readWadeGilesLoosely($0).first }
    return syllables.count == split.count ? syllables : nil
}
