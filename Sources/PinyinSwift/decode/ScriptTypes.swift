// The port of pinyinjs's src/decode/script-types.ts.

/// An orthography ``PinyinDictionary/toScript(_:tables:options:)`` writes: a
/// script and, for 繁體, a region, as a BCP-47 tag.
///
/// `zh-Hant` alone takes ``defaultRegion``.
public enum ScriptTarget: String, CaseIterable, Hashable, Sendable {
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case zhHantTW = "zh-Hant-TW"
    case zhHantHK = "zh-Hant-HK"
}

/// How a script conversion is carried out.
public struct ScriptOptions: Hashable, Sendable {
    /// Which orthography to write. Defaults to `zh-Hans`.
    public var to: ScriptTarget
    /// The script the text is written in, or `nil` to detect it.
    ///
    /// Worth setting for short text. A run of characters both scripts share
    /// settles nothing, and the conversion then assumes the text needs
    /// converting.
    public var from: Script?

    public init(to: ScriptTarget = .zhHans, from: Script? = nil) {
        self.to = to
        self.from = from
    }
}

/// What settled one character's conversion, strongest first.
public enum ScriptEvidence: String, CaseIterable, Hashable, Sendable {
    /// The character has one form and there was nothing to decide. The only
    /// evidence that comes with no alternatives.
    case locked
    /// A word some source wrote in both scripts settled it.
    case word
    /// The syllable the character was decoded as picked between rival forms.
    case reading
    /// Rival forms existed and nothing separated them, so the commonest was
    /// taken. The only one of the four that is a guess.
    case `default`
}

/// Why one character came out as it did.
public struct ScriptChoice: Hashable, Sendable {
    /// The character as it was written.
    public let from: String
    /// The character as it was converted.
    public let to: String
    public let evidence: ScriptEvidence
    /// The forms the character could also have taken, the character's own
    /// form among them. Empty exactly when the evidence is `locked`.
    public let alternatives: [String]

    public init(from: String, to: String, evidence: ScriptEvidence, alternatives: [String]) {
        self.from = from
        self.to = to
        self.evidence = evidence
        self.alternatives = alternatives
    }
}

/// A converted text, with a choice for every Han character in it.
public struct ScriptConversion: Hashable, Sendable {
    public let text: String
    public let choices: [ScriptChoice]

    public init(text: String, choices: [ScriptChoice]) {
        self.text = text
        self.choices = choices
    }
}
