// The port of pinyinjs's src/transcription/ipa.ts.
//
// A broad transcription, after the IPA column of Wikipedia's comparison of
// the transcription systems. The empty rhyme is [ɨ] after both sibilant
// series, and -o after a labial is [uo]. Nothing above the syllable is
// modelled: no sandhi, no reduction and no 儿化 fusion.

/// How a final is transcribed after a given initial.
private func finalSymbols(_ initial: Initial, _ final: Final) -> String {
    if final == .i, ipaEmptyRhymeInitials.contains(initial) {
        return "ɨ"
    }
    if final == .o, ipaLabialInitials.contains(initial) {
        return "uo"
    }
    return ipaFinalSymbols(final)
}

/// Transcribe a syllable without its tone: 就 jiù becomes `tɕiou`.
public func writeIpaSymbols(_ syllable: Syllable) -> String {
    let suffix = syllable.erhua ? ipaErhuaSuffix : ""
    return (ipaInitialSymbols[syllable.initial] ?? "")
        + finalSymbols(syllable.initial, syllable.final) + suffix
}

/// Transcribe a syllable in IPA: 就 jiù becomes `tɕiou˥˩`.
///
/// Without brackets. Whether it is phonemic or phonetic is the caller's claim
/// to make.
public func writeIpa(_ syllable: Syllable, options: IpaOptions = IpaOptions()) -> String {
    let symbols = writeIpaSymbols(syllable)
    guard let tone = syllable.tone, options.tones != .plain else {
        return symbols
    }
    let table = options.tones == .numbers ? ipaToneNumbers : ipaToneLetters
    return symbols + (table.first { $0.0 == tone }?.1 ?? "")
}

/// Transcribe a word, one syllable after another, run together.
///
/// The tone letters mark where each syllable ends, except after a neutral
/// tone, which writes nothing.
public func writeIpaWord(_ syllables: [Syllable], options: IpaOptions = IpaOptions()) -> String {
    syllables.map { writeIpa($0, options: options) }.joined()
}

/// Every syllable each transcription stands for.
private let index = indexInventory(writeIpaSymbols)

/// The tone each written form stands for, letters and pitch numerals alike.
private let tonesByWritten: [ExactString: Tone] = {
    var tones: [ExactString: Tone] = [:]
    for (tone, written) in ipaToneLetters + ipaToneNumbers where !written.isEmpty {
        tones[ExactString(written)] = tone
    }
    return tones
}()

private let ipaToneLetterScalars: Set<Unicode.Scalar> = ["˥", "˦", "˧", "˨", "˩"]

/// Whether a run of scalars is the whole of the tone written at the end, as
/// `([˥˦˧˨˩]+|214|55|35|51|[0-5])` matches it.
private func isWrittenTone(_ scalars: ArraySlice<Unicode.Scalar>) -> Bool {
    if !scalars.isEmpty, scalars.allSatisfy(ipaToneLetterScalars.contains) {
        return true
    }
    let text = String(String.UnicodeScalarView(scalars))
    if ["214", "55", "35", "51"].contains(where: { $0.isIdentical(to: text) }) {
        return true
    }
    return scalars.count == 1 && scalars.first.map { ("0"..."5").contains($0) } == true
}

/// Take the tone off the end, however it was written: tone letters, a pitch
/// numeral, or a plain digit from 1 to 5.
private func splitTone(_ text: String) -> (String, Tone?) {
    // /^(.*?)(…)$/u takes the earliest start whose rest is a written tone.
    let scalars = Array(text.unicodeScalars)
    var found: Int?
    for start in 0...scalars.count {
        if start > 0, isLineTerminator(scalars[start - 1]) {
            break
        }
        if isWrittenTone(scalars[start...]) {
            found = start
            break
        }
    }
    guard let start = found else {
        return (text, nil)
    }
    let written = String(String.UnicodeScalarView(scalars[start...]))
    let tone = tonesByWritten[ExactString(written)] ?? Int(written).flatMap { Tone(notation: $0) }
    guard let tone else {
        return (text, nil)
    }
    return (String(String.UnicodeScalarView(scalars[..<start])), tone)
}

/// Read an IPA transcription back: `tɕiou˥˩` becomes 就 jiù.
///
/// A transcription of something Mandarin does not have reads as nothing.
public func readIpa(_ text: String) -> [Syllable] {
    let (symbols, tone) = splitTone(text.jsTrimmed.nfc)
    return readIndexed(index, symbols, tone, ipaErhuaSuffix)
}
