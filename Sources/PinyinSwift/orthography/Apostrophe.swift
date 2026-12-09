// The port of pinyinjs's src/orthography/apostrophe.ts. `ApostropheStyle` is
// in decode/ConvertOptions.swift.

/// The apostrophe pinyin uses: the typewriter one, since it is a letter of the
/// orthography rather than punctuation.
private let apostrophe = "'"

/// Whether a word's syllables would read back as themselves without any
/// apostrophes.
///
/// The splitter that parses input is asked, with the tone marks stripped first:
/// `haiou` comes apart as `hai` + `ou`, where `Xian` reads as the one syllable
/// `xian`. A word the splitter cannot read at all counts as ambiguous.
private func isUnambiguous(_ syllables: [String]) -> Bool {
    let toneless = syllables.map { stripToneMarks($0) }
    guard let split = splitSyllables(toneless.joined()) else {
        return false
    }
    return split.count == toneless.count
        && split.enumerated().allSatisfy { at, read in
            toneless[js: at].map { read.isIdentical(to: $0) } ?? false
        }
}

/// Join a word's syllables, writing the 隔音符号 where the orthography wants it.
///
/// GB/T 16159: an apostrophe goes before any syllable of a word that begins
/// with a, o or e and is not the first. 西安 is `Xī'ān` and 女儿 is `nǚ'ér`.
func joinWord(_ syllables: [String], _ style: ApostropheStyle = .always) -> String {
    markWord(syllables, style).joined()
}

/// The same, syllable by syllable, each carrying the 隔音符号 it takes.
///
/// For an output format that keeps the syllables apart. The mark stays on the
/// syllable it belongs to.
func markWord(_ syllables: [String], _ style: ApostropheStyle = .always) -> [String] {
    let marked = syllables.enumerated().map { at, syllable in
        at > 0 && isSeparableStart(syllable) ? "\(apostrophe)\(syllable)" : syllable
    }

    if style == .never || marked.allSatisfy({ !$0.jsHasPrefix(apostrophe) }) {
        return syllables
    }
    return style == .standard && isUnambiguous(syllables) ? syllables : marked
}
