// The port of pinyinjs's src/format/transcription.ts.

/// What a system wants of the capitals the conversion settled.
struct TranscriptionOptions: Sendable {
    /// Whether the system writes capitals. The romanisations do. IPA and
    /// bopomofo do not.
    var capitals = true
}

/// Write a conversion in another transcription system, word by word.
///
/// The word grouping is the conversion's, and only the join between the
/// syllables of a word is the system's. The 隔音符号 is not written.
func toTranscription(
    _ pieces: [ConvertedPiece],
    _ writeWord: ([Syllable]) -> String,
    _ options: TranscriptionOptions = TranscriptionOptions()
) -> String {
    var written: [String] = []
    var word: [Syllable] = []
    var hasCapital = false

    func flush() {
        if word.isEmpty {
            return
        }
        let one = writeWord(word)
        written.append(hasCapital && options.capitals ? capitalised(one) : one)
        word = []
        hasCapital = false
    }

    for piece in pieces {
        guard let syllable = piece.syllable else {
            // A mark pinyin writes and this system does not is dropped
            // rather than ending the word.
            if isPinyinMark(piece) {
                continue
            }
            flush()
            written.append(piece.text)
            continue
        }
        // Adjacent syllable pieces are one word.
        hasCapital = hasCapital || (word.isEmpty && isCapitalised(piece.text))
        word.append(syllable)
    }
    flush()
    return written.joined()
}

extension PinyinDictionary {
    /// Convert hanzi and write the result in another transcription system.
    ///
    /// The words are the ones ``convert(_:options:)`` groups, and each is
    /// written with the system's ``TranscriptionSystem/word`` and its join.
    /// Capitals carry over where the system writes them. Tones are written
    /// unless `options.notation` is ``ToneNotation/plain``. Wade-Giles, Yale
    /// and IPA can leave them off. Bopomofo and Gwoyeu Romatzyh always write
    /// them.
    ///
    /// ```swift
    /// dictionary.toTranscription("你好", system: .bopomofo) // "ㄋㄧˇ ㄏㄠˇ"
    /// ```
    public func toTranscription(
        _ text: String,
        system: TranscriptionSystem,
        options: ConvertOptions = ConvertOptions()
    ) -> String {
        let hasTones = options.notation != .plain
        return PinyinSwift.toTranscription(
            convertWith(scoredDecoder, self, text, options),
            { system.word($0, hasTones) },
            TranscriptionOptions(capitals: system.capitals))
    }

    /// Convert hanzi to Wade-Giles: hanzi, then pinyin, then Wade-Giles.
    ///
    /// Tones are raised digits. `options.notation` ``ToneNotation/plain``
    /// leaves them off, which is how nearly all real Wade-Giles is written.
    ///
    /// ```swift
    /// dictionary.convertToWadeGiles("你好") // "ni³ hao³"
    /// ```
    public func convertToWadeGiles(
        _ text: String, options: ConvertOptions = ConvertOptions()
    ) -> String {
        PinyinSwift.toTranscription(
            convertWith(scoredDecoder, self, text, options),
            {
                writeWadeGilesWord(
                    $0,
                    options: options.notation == .plain
                        ? WadeGilesOptions(tones: .plain) : WadeGilesOptions())
            })
    }
}
