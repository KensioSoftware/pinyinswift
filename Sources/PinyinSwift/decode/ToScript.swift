// The port of pinyinjs's src/decode/script.ts.

extension PinyinDictionary {
    /// Convert a text between the scripts, reporting how each Han character
    /// was settled.
    ///
    /// The text is segmented and read with the lattice, so a reading can pick
    /// between rival forms in both directions: 发 is 發 or 髮, and 乾 is 干 at
    /// `gān` and stays 乾 at `qián`. Evidence is taken strongest first: a word
    /// some source wrote in both scripts, then the character at its decoded
    /// reading, then the character's commonest form.
    ///
    /// This converts orthography only. 軟體 and 软件 are different words, and
    /// turning one into the other is translation.
    public func toScriptPieces(
        _ text: String,
        tables: ScriptTables,
        options: ScriptOptions = ScriptOptions()
    ) -> ScriptConversion {
        let (script, region) = targetOf(options.to)
        let table = script == .hans ? tables.toSimplified : tables.toTraditional
        let words = script == .hans ? tables.simplifiedWords : tables.traditionalWords

        // Text already in the target script must stay out of the conversion
        // tables. Plenty of characters are current in both scripts: 准 is 简体
        // for 準 and a 繁體 character of its own, so 准將 would come back 準將.
        let source = options.from ?? detectScript(text, tables.hansOnly, tables.hantOnly)
        let isSameScript = source == script
        let runTables = ScriptRunTables(dictionary: self, table: table, words: words)

        var converted = ""
        var choices: [ScriptChoice] = []

        for run in splitRuns(text) {
            if !run.isHan {
                converted += run.text
                continue
            }
            let characters = toCharacters(run.text)
            var from = 0
            // 繁體 glyph variants are folded to the canonical form first, so
            // that a Hong Kong input converts as its Taiwan spelling would.
            for word in decodeRun(self, run.text, readingRules) {
                let canonical = toCanonicalGlyphs(word.text)
                let isAligned = word.reading.count == characterCount(canonical)
                let chosen = applyRegion(
                    isSameScript
                        ? keepWord(canonical)
                        : convertInRun(runTables, canonical, word.reading, characters, from),
                    word.reading,
                    region,
                    isAligned
                )
                let written = toCharacters(word.text)
                // The conversion reads the folded glyphs, but `from` is the
                // character as it was written. Folding maps one character to
                // one, so the two line up.
                choices += chosen.enumerated().map { index, choice in
                    guard let character = written[js: index],
                        !character.isIdentical(to: choice.from)
                    else {
                        return choice
                    }
                    return ScriptChoice(
                        from: character,
                        to: choice.to,
                        evidence: choice.evidence,
                        alternatives: choice.alternatives
                    )
                }
                converted += chosen.map(\.to).joined()
                from += written.count
            }
        }

        return ScriptConversion(text: converted, choices: choices)
    }

    /// Convert a text between the scripts.
    /// ``toScriptPieces(_:tables:options:)``, joined.
    ///
    /// ```swift
    /// dictionary.toScript("我的头发", tables: tables, options: ScriptOptions(to: .zhHant)) // "我的頭髮"
    /// ```
    public func toScript(
        _ text: String,
        tables: ScriptTables,
        options: ScriptOptions = ScriptOptions()
    ) -> String {
        toScriptPieces(text, tables: tables, options: options).text
    }
}

/// Whether a converted character was a guess: rival forms existed and neither
/// a word nor the reading separated them.
public func isUncertainChoice(_ choice: ScriptChoice) -> Bool {
    choice.evidence == .default
}
