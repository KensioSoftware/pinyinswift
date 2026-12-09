// The port of pinyinjs's src/script/conversion-format.ts: the separators and
// line tags of script.map, shared by the reader and the writer.

let scriptColumn: Unicode.Scalar = "\t"

let scriptLine: Unicode.Scalar = "\n"

let scriptReading: Unicode.Scalar = ","

let scriptReadingForm: Unicode.Scalar = "="

/// Line tags, one per table, so that all six ship as one file.
enum ScriptTag {
    static let toTraditional = "t"
    static let toSimplified = "s"
    static let traditionalWord = "w"
    static let simplifiedWord = "x"
    static let hansOnly = "h"
    static let hantOnly = "H"
}
