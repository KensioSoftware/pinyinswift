// The port of pinyinjs's src/transcription/systems.ts.

/// What each transcription system is called.
public enum TranscriptionSystemName: String, CaseIterable, Hashable, Sendable {
    case bopomofo
    case wadeGiles = "wade-giles"
    case yale
    case gwoyeu
    case ipa
}

/// How one system writes a reading, and what it declares itself to be.
///
/// Each system's `write…Word` function is taken apart into the syllable write
/// and the separator it joins on, so a caller can put its own markup or
/// annotation around one syllable at a time.
public struct TranscriptionSystem: Sendable {
    /// What the system is called.
    public let name: TranscriptionSystemName

    /// Write one syllable, with its tone or without it.
    ///
    /// The flag is false where the caller asked for no tone notation. Only
    /// Wade-Giles, Yale and IPA honour it. Bopomofo marks the tone with a
    /// symbol of the script and Gwoyeu Romatzyh spells it into the syllable,
    /// so those two ignore it.
    public let write: @Sendable (_ syllable: Syllable, _ hasTones: Bool) -> String

    /// What the system writes between two syllables of one word.
    public let separator: String

    /// Write a whole word, which is ``write`` and ``separator`` together.
    public let word: @Sendable (_ syllables: [Syllable], _ hasTones: Bool) -> String

    /// Whether the system writes the capitals the conversion settled.
    ///
    /// The three romanisations do. IPA writes symbols, which have no case,
    /// and bopomofo is a script without case.
    public let capitals: Bool

    /// The BCP 47 script subtag of what the system writes: `Latn` for the
    /// romanisations and IPA, `Bopo` for bopomofo.
    public let script: String

    /// The BCP 47 variant subtag naming the system, where one is registered
    /// (`wadegile` and `fonipa`). Yale and Gwoyeu Romatzyh have none.
    public let variant: String?

    /// Bopomofo (注音符號), written with spaces between syllables.
    public static let bopomofo = TranscriptionSystem(
        name: .bopomofo,
        write: { syllable, _ in writeBopomofo(syllable) },
        separator: " ",
        word: { syllables, _ in writeBopomofoWord(syllables) },
        capitals: false,
        script: "Bopo",
        variant: nil
    )

    /// Wade-Giles, written with hyphens between syllables.
    public static let wadeGiles = TranscriptionSystem(
        name: .wadeGiles,
        write: { syllable, hasTones in
            writeWadeGiles(
                syllable, options: hasTones ? WadeGilesOptions() : WadeGilesOptions(tones: .plain))
        },
        separator: "-",
        word: { syllables, hasTones in
            writeWadeGilesWord(
                syllables, options: hasTones ? WadeGilesOptions() : WadeGilesOptions(tones: .plain))
        },
        capitals: true,
        script: "Latn",
        variant: "wadegile"
    )

    /// Yale, written solid.
    public static let yale = TranscriptionSystem(
        name: .yale,
        write: { syllable, hasTones in
            writeYale(syllable, options: hasTones ? YaleOptions() : YaleOptions(tones: .plain))
        },
        separator: "",
        word: { syllables, hasTones in
            writeYaleWord(syllables, options: hasTones ? YaleOptions() : YaleOptions(tones: .plain))
        },
        capitals: true,
        script: "Latn",
        variant: nil
    )

    /// Gwoyeu Romatzyh, written solid.
    public static let gwoyeu = TranscriptionSystem(
        name: .gwoyeu,
        write: { syllable, _ in writeGwoyeu(syllable) },
        separator: "",
        word: { syllables, _ in writeGwoyeuWord(syllables) },
        capitals: true,
        script: "Latn",
        variant: nil
    )

    /// The IPA, written solid.
    public static let ipa = TranscriptionSystem(
        name: .ipa,
        write: { syllable, hasTones in
            writeIpa(syllable, options: hasTones ? IpaOptions() : IpaOptions(tones: .plain))
        },
        separator: "",
        word: { syllables, hasTones in
            writeIpaWord(syllables, options: hasTones ? IpaOptions() : IpaOptions(tones: .plain))
        },
        capitals: false,
        script: "Latn",
        variant: "fonipa"
    )
}

/// Every system, in the order pinyinjs's `transcribe` table writes its columns.
public let transcriptionSystems: [TranscriptionSystem] = [
    .bopomofo, .wadeGiles, .yale, .gwoyeu, .ipa,
]

/// The system a name stands for, or `nil` for a name that is not one.
public func transcriptionSystemNamed(_ name: String?) -> TranscriptionSystem? {
    transcriptionSystems.first { $0.name.rawValue == name }
}
