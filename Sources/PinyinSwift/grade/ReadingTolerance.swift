// The port of pinyinjs's src/grade/reading-tolerance.ts.

/// The other corner of the sandhi square.
///
/// A learner may write the underlying tones or the tones said, so 你好 is
/// right as `nǐ hǎo` and as `ní hǎo`. Inverting both switches at once reaches
/// every tone in two conversions rather than four, because 一 and 不 sandhi
/// and third-tone sandhi never touch the same syllable.
func oppositeSandhi(_ sandhi: SandhiOptions) -> SandhiOptions {
    SandhiOptions(yiBu: !sandhi.yiBu, thirdTone: !sandhi.thirdTone)
}

/// The setting that leaves toneless every 不 another gives a tone, and gives
/// a tone to every 不 the other leaves toneless.
///
/// 对不起 is right as `duìbuqǐ` and as `duìbùqǐ`, and 睡不着 as `shuì bu
/// zháo` and as `shuì bù zháo`, whichever a conversion writes.
private func oppositeBu(_ scope: TonelessBu) -> TonelessBu {
    switch scope {
    case .words: .phrases
    case .phrases: .words
    case .all: .never
    case .never: .all
    }
}

/// The options with the toneless 不 and 方位词 swapped.
func oppositeToneless(_ options: ConvertOptions) -> ConvertOptions {
    var swapped = options
    swapped.tonelessBu = oppositeBu(options.tonelessBu)
    swapped.tonelessLocalisers = !options.tonelessLocalisers
    return swapped
}

/// The readings the decode turned down without much reason to.
///
/// A rejected reading costing less than ``readingCharge`` was available
/// without breaking a dictionary word apart, so a learner who chose it is not
/// wrong. Only a rejected reading of exactly the one character this syllable
/// reads counts.
func rejectedReadings(_ syllable: ReadingSyllable) -> [Syllable] {
    let piece = syllable.piece
    guard let source = piece.source, toCharacters(source).count == 1 else {
        return []
    }
    return (piece.confidence?.alternatives ?? []).compactMap { alternative in
        guard alternative.cost < readingCharge,
            alternative.to - alternative.from == 1,
            alternative.reading.count == 1,
            let first = alternative.reading.first
        else {
            return nil
        }
        return first
    }
}

/// Gather readings into the spellings and the tones each may carry.
func acceptedReadings(_ readings: [Syllable]) -> [ExactString: Set<Tone?>] {
    var accepted: [ExactString: Set<Tone?>] = [:]
    for syllable in readings {
        accepted[ExactString(writeSyllableSpelling(syllable)), default: []].insert(syllable.tone)
    }
    return accepted
}

/// The same text converted four ways, one for each source of tolerance.
struct ReadingsEachWay: Sendable {
    /// The answer itself, with the confidence report beside it.
    let written: [ReadingSyllable]
    /// The other corner of the sandhi square, with the toneless 不 and 方位词
    /// swapped as well.
    let said: [ReadingSyllable]
    /// The caller's sandhi with the toneless 不 and 方位词 swapped. This is
    /// where `bù` comes from for a 不 the first writes `bu` and the second
    /// `bú` (忍不住), and where `hé lǐ` comes from for 河里.
    let toned: [ReadingSyllable]
    /// The other spacing convention: dictionary words rather than 分词连写.
    let spaced: [ReadingSyllable]
}

/// Convert the text four ways. Sandhi rewrites tones and grouping moves
/// boundaries, so all four line up syllable for syllable.
func readingsEachWay(
    _ dictionary: PinyinDictionary,
    _ text: String,
    _ options: ConvertOptions
) -> ReadingsEachWay {
    let toned = oppositeToneless(options)
    var said = toned
    said.sandhi = oppositeSandhi(options.sandhi)
    var spaced = options
    spaced.grouping = !options.grouping
    return ReadingsEachWay(
        written: readingSyllables(convertWith(scoredDecoder, dictionary, text, options)),
        said: readingSyllables(convertWith(latticeDecoder, dictionary, text, said)),
        toned: readingSyllables(convertWith(latticeDecoder, dictionary, text, toned)),
        spaced: readingSyllables(convertWith(latticeDecoder, dictionary, text, spaced))
    )
}
