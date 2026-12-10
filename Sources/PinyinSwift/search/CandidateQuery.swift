// The port of pinyinjs's src/search/candidate-query.ts.

/// A query in the form the index is searched by, and the form it is filtered
/// by.
struct CandidateQuery: Sendable {
    /// The folded spelling, which is a reading key.
    let key: String
    /// What was typed, with `v` and `u:` resolved and any tone still on it.
    let written: String
}

/// Put a typed query into both the forms a search needs. Unlike in `match`,
/// a tone mark counts here: the candidate's reading says where each syllable
/// ends, so the mark has somewhere to land.
func readQuery(_ query: String) -> CandidateQuery {
    CandidateQuery(key: foldReading(query), written: writtenQuery(query))
}

/// Fold pinyin as a person writes it into the key the index holds it under.
///
/// `Rèn'shí`, `REN4 SHI2` and `renshi` all fold to `renshi`. The tone goes,
/// whether written as a mark or a digit; the case and the separators go; and
/// `v`, `u:` and ü all become u. The 儿化 r stays. Fold both sides of a
/// search with this when they are spelled differently.
public func foldReading(_ text: String) -> String {
    readingKey(stripToneMarks(writtenQuery(text)))
}

/// The typed query with everything resolved that is not the tone.
private func writtenQuery(_ query: String) -> String {
    replacingQuerySeparators(normaliseUmlaut(query.nfc.lowercased()), with: "")
}
