// The port of pinyinjs's src/search/candidate-narrowing.ts.

/// Which script a caller wants a candidate list written in, and the tables
/// that can tell.
///
/// Both scripts are dictionary keys, so a reading group holds 银行 and 銀行.
/// Pairing them needs the script tables, which the hanzi-to-pinyin path never
/// loads, so the preference carries them.
///
/// ```swift
/// let tables = try ScriptTables()
/// let options = CandidateOptions(script: ScriptPreference(prefer: .hans, tables: tables))
/// index.candidates(for: "yinhang", options: options) // 银行, without 銀行
/// ```
public struct ScriptPreference: Sendable {
    /// The script to keep where both writings of a word are candidates.
    public var prefer: Script
    /// The conversion tables.
    public var tables: ScriptTables

    public init(prefer: Script, tables: ScriptTables) {
        self.prefer = prefer
        self.tables = tables
    }
}

/// How a candidate list is narrowed.
public struct CandidateOptions: Sendable {
    /// How many candidates to return at most, or `nil` for all of them.
    public var limit: Int?
    /// Keep one writing of a word rather than both.
    public var script: ScriptPreference?

    public init(limit: Int? = nil, script: ScriptPreference? = nil) {
        self.limit = limit
        self.script = script
    }
}

/// Keep one writing of a word where the list holds both scripts.
///
/// Paired by 简体 form, the one both writings agree on. The kept writing
/// takes the rank of the better placed of the two.
private func preferScript(_ words: [String], _ script: ScriptPreference) -> [String] {
    func isWanted(_ word: String, _ simplified: String) -> Bool {
        script.prefer == .hans
            ? word.isIdentical(to: simplified) : !word.isIdentical(to: simplified)
    }

    var chosen: [ExactString: String] = [:]
    var order: [String] = []
    for word in words {
        let simplified = script.tables.toSimplified.convertCharacters(word)
        guard let held = chosen[ExactString(simplified)] else {
            chosen[ExactString(simplified)] = word
            order.append(simplified)
            continue
        }
        if !isWanted(held, simplified), isWanted(word, simplified) {
            chosen[ExactString(simplified)] = word
        }
    }
    return order.map { chosen[ExactString($0)] ?? $0 }
}

/// Apply the caller's options to a ranked list: the script first, then the
/// limit, so the limit counts what the caller will see.
func narrowCandidates(_ found: [String], _ options: CandidateOptions) -> [String] {
    let preferred = options.script.map { preferScript(found, $0) } ?? found
    guard let limit = options.limit else {
        return preferred
    }
    return Array(preferred.prefix(max(0, limit)))
}
