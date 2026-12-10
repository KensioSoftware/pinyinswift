// The port of pinyinjs's src/grade/check.ts.

/// What one syllable of a typed transcription turned out to be.
///
/// `toneless` differs from `tone`: leaving the tone off is not writing the
/// wrong one. ``CheckOptions/tones`` decides whether it counts against the
/// score.
public enum PinyinVerdict: String, CaseIterable, Hashable, Sendable {
    case correct
    /// The right syllable with no tone written.
    case toneless
    /// The right syllable in the wrong tone.
    case tone
    /// A different syllable.
    case wrong
    /// Expected and not typed.
    case missing
    /// Typed and not expected.
    case extra
}

/// Where a typed syllable falls against the word boundaries of the reading.
///
/// `split` is one word written as two, as `yín háng` for 银行. `joined` is two
/// words run into one. Both are reported whatever ``CheckOptions/spacing``
/// says.
public enum SpacingVerdict: String, CaseIterable, Hashable, Sendable {
    case correct
    case split
    case joined
}

/// Whether one dimension of the writing has to be right for a perfect score.
///
/// `optional` reports the verdict and counts the syllable correct anyway.
/// `required` counts it wrong.
public enum CheckRequirement: String, CaseIterable, Hashable, Sendable {
    case optional
    case required
}

/// How a transcription is checked.
public struct CheckOptions: Sendable {
    /// Whether a tone has to be written. Defaults to `optional`.
    public var tones: CheckRequirement
    /// Whether the word spacing has to be right. Defaults to `optional`,
    /// because the word grouping graded against is not a complete
    /// implementation of the standard, and a learner may have been taught
    /// another.
    public var spacing: CheckRequirement
    /// The options of the conversion the expected reading comes from. Reading
    /// hints are worth giving here: an exercise knows which sense of 长 its
    /// sentence uses.
    public var conversion: ConvertOptions

    public init(
        tones: CheckRequirement = .optional,
        spacing: CheckRequirement = .optional,
        conversion: ConvertOptions = ConvertOptions()
    ) {
        self.tones = tones
        self.spacing = spacing
        self.conversion = conversion
    }
}

/// One syllable of a check: what was expected there, and what was typed.
public struct CheckedSyllable: Hashable, Sendable {
    public let verdict: PinyinVerdict
    /// Where this syllable falls against the word boundaries, or `nil` for a
    /// syllable that was only expected or only typed.
    public let spacing: SpacingVerdict?
    /// Whether this counts as right in ``PinyinCheck/score``.
    public let isCorrect: Bool
    /// The reading expected here, or `nil` where nothing was expected.
    public let expected: Syllable?
    /// What was typed here, parsed. `nil` where nothing was typed, or where
    /// what was typed is not a syllable.
    public let actual: Syllable?
    /// What was typed here, exactly as written, or empty where nothing was.
    public let text: String
    /// The characters the expected syllable reads. `nil` where the syllable
    /// reads on into the characters named before it, and where nothing was
    /// expected.
    public let source: String?
    /// Where those characters start, in Unicode scalars from the start of the
    /// text.
    public let at: Int?
}

/// A typed transcription marked against the text it was written for.
public struct PinyinCheck: Hashable, Sendable {
    /// One entry per syllable expected or typed, in order.
    public let syllables: [CheckedSyllable]
    /// Whether every syllable counted as correct.
    public let isCorrect: Bool
    /// The share of the syllables that counted as correct, from 0 to 1.
    ///
    /// Taken over the entries reported, so an extra syllable costs as much as
    /// a missing one.
    public let score: Double
    /// The reading that was expected.
    public let reading: [Syllable]
}

/// Mark one pairing. A syllable counts as right only where both its reading
/// and its spacing are right, or not required.
private func checkPair(
    _ expected: ExpectedSyllable?,
    _ actual: TypedSyllable?,
    _ options: CheckOptions
) -> CheckedSyllable {
    let verdict: PinyinVerdict
    let spacing: SpacingVerdict?
    if let expected, let actual {
        verdict = verdictFor(expected, actual)
        spacing = spacingFor(expected, actual)
    } else {
        verdict = expected == nil ? .extra : .missing
        spacing = nil
    }

    let readRight = verdict == .correct || (verdict == .toneless && options.tones == .optional)
    let spacedRight = spacing != .split && spacing != .joined ? true : options.spacing == .optional

    return CheckedSyllable(
        verdict: verdict,
        spacing: spacing,
        isCorrect: readRight && spacedRight,
        expected: expected?.syllable,
        actual: actual?.syllable,
        text: actual?.text ?? "",
        source: expected?.source,
        at: expected?.at
    )
}

extension PinyinDictionary {
    /// Mark a typed pinyin transcription against the text it was written for.
    ///
    /// ```swift
    /// dictionary.check("bei3jing3", against: "北京").syllables.map(\.verdict)
    /// // [.correct, .tone]
    /// ```
    ///
    /// The check is fair in ways a string comparison cannot be:
    ///
    /// - Tone marks and tone digits both parse, mixed freely.
    /// - A reading the decoder was unsure of is accepted, where another
    ///   reading of the same character was nearly as likely. 银行 is not one
    ///   of those, so `yínxíng` is wrong.
    /// - Sandhi is accepted either way: `nǐ hǎo` and `ní hǎo` both pass.
    /// - A syllable typed without a tone is `toneless` rather than `tone`.
    ///   A neutral tone typed without a mark is correct.
    /// - Apostrophes are neither boundaries nor sounds.
    ///
    /// Word spacing is graded separately, and counts only where
    /// ``CheckOptions/spacing`` requires it.
    ///
    /// Each ``CheckedSyllable`` names the characters it reads and where they
    /// are, so a mistake can be shown against the text. The check costs three
    /// conversions of the text.
    public func check(
        _ typed: String,
        against text: String,
        options: CheckOptions = CheckOptions()
    ) -> PinyinCheck {
        let expected = expectedReading(self, text, options.conversion)
        let actual = typedReading(typed)

        let syllables = pairSyllables(
            expected.map { writeSyllableSpelling($0.syllable) },
            actual.map(\.base)
        )
        .map { pair in
            checkPair(
                pair.expected.map { expected[$0] },
                pair.actual.map { actual[$0] },
                options
            )
        }
        let correct = syllables.filter(\.isCorrect).count

        return PinyinCheck(
            syllables: syllables,
            isCorrect: correct == syllables.count,
            score: syllables.isEmpty ? 1 : Double(correct) / Double(syllables.count),
            reading: expected.map(\.syllable)
        )
    }
}
