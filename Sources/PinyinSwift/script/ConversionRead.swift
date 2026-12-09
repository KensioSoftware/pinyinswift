// The port of pinyinjs's src/script/conversion-read.ts.

/// The six tables as read from `script.map`.
struct ReadScriptTables {
    var toTraditional = CharacterTable()
    var toSimplified = CharacterTable()
    var traditionalWords = WordTable()
    var simplifiedWords = WordTable()
    var hansOnly = ScriptCharacters()
    var hantOnly = ScriptCharacters()
}

/// Split UTF-8 bytes at an ASCII separator, as JavaScript's `split` does:
/// every separator cuts, so empty pieces are kept. The separators are ASCII,
/// so a cut never falls inside a character.
private func splitBytes(
    _ bytes: ArraySlice<UInt8>, _ separator: Unicode.Scalar
) -> [ArraySlice<UInt8>] {
    bytes.split(separator: UInt8(separator.value), omittingEmptySubsequences: false)
}

/// The text of some UTF-8 bytes.
private func text(_ bytes: ArraySlice<UInt8>) -> String {
    String(decoding: bytes, as: UTF8.self)
}

/// Read one character table line into its conversion.
private func readConversion(
    _ to: String, _ readings: ArraySlice<UInt8>, _ also: String
) -> CharacterConversion {
    let pairs = readings.isEmpty ? [] : splitBytes(readings, scriptReading)
    var byReading: [ReadingForm] = []
    for pair in pairs {
        let parts = splitBytes(pair, scriptReadingForm)
        let key = parts.first.map(text) ?? ""
        let form = parts.count > 1 ? text(parts[1]) : ""
        guard !form.isEmpty else {
            continue
        }
        // A JavaScript Map keeps a repeated key's first place and its last
        // value.
        if let at = byReading.firstIndex(where: { $0.reading.isIdentical(to: key) }) {
            byReading[at] = ReadingForm(reading: key, form: form)
        } else {
            byReading.append(ReadingForm(reading: key, form: form))
        }
    }
    return CharacterConversion(
        to: to, byReading: byReading, also: also.isEmpty ? [] : toCharacters(also))
}

/// Read the tables from the text of `script.map`.
///
/// Lines with an unknown tag are skipped, so that a later version can add a
/// table without an older reader refusing the file.
func readScriptTables(_ source: String) -> ReadScriptTables {
    readScriptTables(bytes: Array(source.utf8)[...])
}

/// Read the tables from the UTF-8 bytes of `script.map`.
func readScriptTables(bytes: ArraySlice<UInt8>) -> ReadScriptTables {
    var tables = ReadScriptTables()
    for line in splitBytes(bytes, scriptLine) {
        let columns = splitBytes(line, scriptColumn)
        let tag = columns[js: 0].map(text) ?? ""
        let from = columns[js: 1].map(text) ?? ""
        let to = columns[js: 2].map(text) ?? ""
        if from.isEmpty {
            continue
        }
        let readings = columns[js: 3] ?? []
        let also = columns[js: 4].map(text) ?? ""
        switch tag {
        case ScriptTag.toTraditional:
            tables.toTraditional.set(from, readConversion(to, readings, also))
        case ScriptTag.toSimplified:
            tables.toSimplified.set(from, readConversion(to, readings, also))
        case ScriptTag.traditionalWord:
            tables.traditionalWords.set(from, to)
        case ScriptTag.simplifiedWord:
            tables.simplifiedWords.set(from, to)
        case ScriptTag.hansOnly:
            tables.hansOnly.insert(from)
        case ScriptTag.hantOnly:
            tables.hantOnly.insert(from)
        default:
            break
        }
    }
    return tables
}
