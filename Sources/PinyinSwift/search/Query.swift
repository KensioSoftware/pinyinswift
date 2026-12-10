// The port of pinyinjs's src/search/query.ts.

/// The one separator a normalised query is written with.
private let querySeparator = UInt16(UInt8(ascii: " "))

/// Whether a scalar is one a query may write between syllables: whitespace,
/// the apostrophe of the 隔音符号 in its three forms, or a hyphen.
func isQuerySeparator(_ scalar: Unicode.Scalar) -> Bool {
    scalar.isJavaScriptWhitespace || "'’‘-".unicodeScalars.contains(scalar)
}

/// Replace each run of query separators with a replacement, as
/// `replaceAll(/[\s'’‘-]+/gu, replacement)` does.
func replacingQuerySeparators(_ text: String, with replacement: String) -> String {
    var result = String.UnicodeScalarView()
    var inRun = false
    for scalar in text.unicodeScalars {
        if isQuerySeparator(scalar) {
            if !inRun {
                result.append(contentsOf: replacement.unicodeScalars)
            }
            inRun = true
            continue
        }
        inRun = false
        result.append(scalar)
    }
    return String(result)
}

/// Whether a code unit is a tone digit, 0 to 5.
func isToneDigit(_ unit: UInt16?) -> Bool {
    guard let unit else {
        return false
    }
    return unit >= UInt16(UInt8(ascii: "0")) && unit <= UInt16(UInt8(ascii: "5"))
}

/// The tone a digit names, 0 and 5 both being the neutral tone.
func toneFromNotation(_ value: Int) -> Tone? {
    value == 0 ? .neutral : Tone(rawValue: value)
}

/// Put a typed query into the one form the matcher reads.
///
/// Case is dropped, every separator becomes a single space, and `v` and `u:`
/// become ü. A tone written as a mark is dropped. A tone written as a digit is
/// kept, because the digit says where its syllable ends.
func normaliseQuery(_ query: String) -> String {
    replacingQuerySeparators(
        normaliseUmlaut(stripToneMarks(query.nfc.lowercased())), with: " "
    ).jsTrimmed
}

/// Step over any separators at a position, which fall between syllables.
func skipSeparators(_ query: [UInt16], _ at: Int) -> Int {
    var next = at
    while next < query.count, query[next] == querySeparator {
        next += 1
    }
    return next
}

/// One way a query can account for one syllable.
struct QueryChunk: Hashable, Sendable {
    /// Where the query has been read up to, once this chunk is taken.
    let next: Int
    /// Whether the syllable was written out in full, rather than abbreviated.
    let isFull: Bool
}

/// Whether `text` holds `prefix` starting at `at`, compared by code unit.
func startsWith(_ text: [UInt16], _ prefix: [UInt16], at: Int) -> Bool {
    guard at >= 0, at + prefix.count <= text.count else {
        return false
    }
    for offset in 0..<prefix.count where text[at + offset] != prefix[offset] {
        return false
    }
    return true
}

/// How a syllable may be abbreviated in a query: its first letter, and its
/// initial, so that a retroflex keeps its h (中文 is `zw` or `zhw`).
private func abbreviationsOf(_ syllable: Syllable, _ spelling: [UInt16]) -> [[UInt16]] {
    let first = Array(spelling.prefix(1))
    let initial = Array(syllable.initial.rawValue.utf16)
    var found: [[UInt16]] = []
    for abbreviation in [first, initial]
    where !abbreviation.isEmpty && abbreviation.count < spelling.count
        && !found.contains(abbreviation)
    {
        found.append(abbreviation)
    }
    return found
}

/// Every way the query at a position can account for one syllable.
///
/// Written out in full, optionally with the tone as a digit that must agree
/// with the reading; abbreviated to its initial; or cut short by the query
/// ending. The last is allowed only at the end of the query.
///
/// Returns one chunk per distinct position the query can be read up to.
func readQueryChunks(_ query: [UInt16], _ at: Int, _ syllable: Syllable) -> [QueryChunk] {
    let spelling = Array(writeSyllableSpelling(syllable).utf16)
    var order: [Int] = []
    var found: [Int: Bool] = [:]

    func take(_ next: Int, _ isFull: Bool) {
        if found[next] == nil {
            order.append(next)
        }
        found[next] = (found[next] ?? false) || isFull
    }

    if startsWith(query, spelling, at: at) {
        let after = at + spelling.count
        let digit = query[js: after]
        // A reading with no tone written cannot contradict one.
        if isToneDigit(digit),
            let digit,
            syllable.tone == nil
                || toneFromNotation(Int(digit - UInt16(UInt8(ascii: "0")))) == syllable.tone
        {
            take(after + 1, true)
        }
        take(after, true)
    }

    for abbreviation in abbreviationsOf(syllable, spelling)
    where startsWith(query, abbreviation, at: at) {
        take(at + abbreviation.count, false)
    }

    let tail = query.jsSlice(at)
    if !tail.isEmpty, tail.count < spelling.count, spelling.starts(with: tail) {
        take(query.count, false)
    }

    return order.map { QueryChunk(next: $0, isFull: found[$0] ?? false) }
}
