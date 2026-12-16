// The port of pinyinjs's src/format/inline.ts.

// Writing the reading in brackets after the Chinese in a mixed text.
//
// For notes, vocabulary lists and English prose that quotes Chinese: the text
// is left as it was, and each stretch of Chinese gains its reading after it.
// Finding the stretches is InlineStretches.swift.

/// How the readings written inline are converted.
public struct InlineOptions: Sendable {
    /// The options of the conversion each reading comes from.
    public var conversion: ConvertOptions
    /// A system to write the reading in instead of pinyin: one of
    /// ``TranscriptionSystem/bopomofo``, ``TranscriptionSystem/wadeGiles``,
    /// ``TranscriptionSystem/yale``, ``TranscriptionSystem/gwoyeu`` and
    /// ``TranscriptionSystem/ipa``, or a ``TranscriptionSystem`` of the
    /// caller's own. `nil` writes pinyin.
    public var transcription: TranscriptionSystem?

    public init(
        conversion: ConvertOptions = ConvertOptions(),
        transcription: TranscriptionSystem? = nil
    ) {
        self.conversion = conversion
        self.transcription = transcription
    }
}

extension PinyinDictionary {
    /// Add the reading in brackets after each stretch of Chinese in a text.
    ///
    /// Everything that is not Chinese is left exactly as it was, so the
    /// formatting of a list or a Markdown document survives:
    ///
    /// ```swift
    /// dictionary.convertInline("- 零 zero") // "- 零 (líng) zero"
    /// ```
    ///
    /// A stretch is Han characters with the Chinese punctuation and the digits
    /// between them. A stretch holding more than one sentence gets a reading
    /// after each, so a paragraph of Chinese reads sentence by sentence rather
    /// than ending on one long bracket. A quote mark or bracket goes into a
    /// reading only with its partner, so a quotation of two sentences reads
    /// without its quotes.
    ///
    /// A stretch already followed by its own reading in brackets is left
    /// alone, so running a document through twice does not write every reading
    /// twice.
    public func convertInline(
        _ text: String, options: InlineOptions = InlineOptions()
    ) -> String {
        let units = Array(text.utf16)
        var written: [String] = []
        var end = 0
        for segment in splitStretches(text) {
            if !segment.isChinese {
                written.append(segment.text)
                end += segment.text.utf16.count
                continue
            }
            for sentence in sentencesOf(segment.text) {
                end += sentence.utf16.count
                let readable = readablePart(sentence)
                let reading = withoutLoneMarks(inlineReading(readable, options))
                // A stretch the dictionary has no reading for gets no
                // brackets, since its reading would repeat it and a second
                // run would read the copy again.
                written.append(
                    reading.isIdentical(to: readable)
                        ? sentence
                        : sentence + bracketed(reading, units, end))
            }
        }
        return written.joined()
    }

    /// The reading of one stretch, in pinyin or the system asked for.
    private func inlineReading(_ text: String, _ options: InlineOptions) -> String {
        guard let transcription = options.transcription else {
            return convert(text, options: options.conversion)
        }
        return toTranscription(text, system: transcription, options: options.conversion)
    }
}

/// The reading as it is written after its stretch, which ends at the UTF-16
/// offset `end` in the text.
///
/// Empty where the text already carries it, after any space and closing marks,
/// and followed by a space where the next thing is a word rather than
/// punctuation or a gap. The closing quote of a quotation read sentence by
/// sentence stands between the last sentence and its reading, and a second run
/// finds the stretch ending before it.
private func bracketed(_ reading: String, _ text: [UTF16.CodeUnit], _ end: Int) -> String {
    let written = "(\(reading))"
    var next = end
    while next < text.count, isSkippedBeforeReading(text[next]) {
        next += 1
    }
    if reading.isEmpty || text[next...].starts(with: written.utf16) {
        return ""
    }
    let following = String(decoding: text[end..<min(end + 2, text.count)], as: UTF16.self)
    return isSpacedAfter(following) ? " \(written) " : " \(written)"
}

/// Whether a code unit is whitespace, as `/\s/u` tests it, or a closing mark.
private func isSkippedBeforeReading(_ unit: UTF16.CodeUnit) -> Bool {
    guard let scalar = Unicode.Scalar(unit) else {
        return false
    }
    return scalar.isJavaScriptWhitespace || inlineClosers.contains(String(scalar))
}

/// Whether what follows needs a space between it and the closing bracket: a
/// word, which here is a letter or a number, and Han is letters. Punctuation
/// and Markdown marks such as the `**` closing a bold stretch stay against it.
private func isSpacedAfter(_ following: String) -> Bool {
    isInlineWord(following)
}
