// The port of pinyinjs's src/search/candidate-writings.ts.

/// Every tone a syllable that wrote none could be standing for.
private let toneDigits = ["1", "2", "3", "4", "5"]

/// The 儿化 suffix, the one letter a reading key keeps and a query may leave
/// off.
let erhuaSuffix = "r"

/// Every way a typist may write one syllable of a stored reading.
///
/// `shi4` is written `shi`, `shi4` or `shì`. `lü4` adds `lu` and `lu4`. An
/// 儿化 `wanr2` adds the whole set again with the r left off. 儿 itself,
/// `er2`, keeps its r, so `e` does not answer with 儿.
private func writingsOf(_ token: String) -> [[UInt16]] {
    let units = Array(token.utf16)
    let toned = isToneDigit(units.last)
    let digit = toned ? String(decoding: units.suffix(1), as: UTF16.self) : ""
    let spelling = toned ? String(decoding: units.dropLast(), as: UTF16.self) : token
    let syllable = readSyllable(token)
    // A reading with no tone written cannot contradict one, so a query may
    // write any.
    let tones = toned ? [digit] : toneDigits

    var written: [[UInt16]] = []
    var seen = Set<[UInt16]>()
    func insert(_ form: String) {
        let units = Array(form.utf16)
        if seen.insert(units).inserted {
            written.append(units)
        }
    }
    func add(_ form: String) {
        let plain = form.jsReplacingAll("ü", with: "u")
        insert(form)
        insert(plain)
        for tone in tones {
            insert(form + tone)
            insert(plain + tone)
        }
        if !toned {
            for tone in Tone.allCases {
                insert(applyToneMark(form, tone))
            }
        }
    }
    add(spelling)
    if let syllable {
        insert(writeSyllable(syllable, notation: .marks))
        if syllable.erhua {
            add(
                String(
                    decoding: Array(spelling.utf16).dropLast(erhuaSuffix.utf16.count),
                    as: UTF16.self))
            var plain = syllable
            plain.erhua = false
            insert(writeSyllable(plain, notation: .marks))
        }
    }
    return written
}

/// Whether a query spells a reading, syllable by syllable.
///
/// Walked as a set of positions the query can have been read up to, because a
/// syllable's writings differ in length: `wanr2` is `wan` or `wanr`.
func spells(_ query: [UInt16], _ reading: String, _ writings: inout [String: [[UInt16]]]) -> Bool {
    var reached: Set<Int> = [0]
    for token in reading.split(separator: " ", omittingEmptySubsequences: false).map(String.init) {
        let forms: [[UInt16]]
        if let held = writings[token] {
            forms = held
        } else {
            forms = writingsOf(token)
            writings[token] = forms
        }
        var next = Set<Int>()
        for at in reached {
            for form in forms where startsWith(query, form, at: at) {
                next.insert(at + form.count)
            }
        }
        if next.isEmpty {
            return false
        }
        reached = next
    }
    return reached.contains(query.count)
}
