// The port of pinyinjs's src/script/conversion-write.ts.

/// Write one character table's lines.
private func writeCharacterTable(_ tag: String, _ table: CharacterTable) -> [String] {
    table.characters.map { character in
        let conversion = table[character]!
        let readings = conversion.byReading
            .map { $0.reading + String(scriptReadingForm) + $0.form }
            .joined(separator: String(scriptReading))
        let also = conversion.also.joined()
        var columns = [tag, character, conversion.to, readings, also]
        // Trailing empty columns say nothing and are dropped.
        while columns.last?.isEmpty == true {
            columns.removeLast()
        }
        return columns.joined(separator: String(scriptColumn))
    }
}

/// Write the tables as the text of `script.map`.
public func writeScriptTables(_ tables: ScriptTables) -> String {
    let column = String(scriptColumn)
    let lines: [String] =
        writeCharacterTable(ScriptTag.toTraditional, tables.toTraditional)
        + writeCharacterTable(ScriptTag.toSimplified, tables.toSimplified)
        + tables.traditionalWords.words.map {
            [ScriptTag.traditionalWord, $0, tables.traditionalWords[$0]!].joined(separator: column)
        }
        + tables.simplifiedWords.words.map {
            [ScriptTag.simplifiedWord, $0, tables.simplifiedWords[$0]!].joined(separator: column)
        }
        + tables.hansOnly.characters.map { [ScriptTag.hansOnly, $0].joined(separator: column) }
        + tables.hantOnly.characters.map { [ScriptTag.hantOnly, $0].joined(separator: column) }
        + [""]
    return lines.joined(separator: String(scriptLine))
}
