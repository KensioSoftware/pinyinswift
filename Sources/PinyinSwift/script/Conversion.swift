// The port of pinyinjs's src/script/conversion.ts.

import Foundation

/// How one character converts into the other script.
///
/// A default form, plus the readings that take a different form: 发 is 發 by
/// default and 髮 when read `fà`.
public struct CharacterConversion: Hashable, Sendable {
    /// The form taken when no reading is known, or none of them applies.
    public let to: String
    /// Forms taken at particular readings, keyed by numbered pinyin, in the
    /// order the tables list them. Empty when no reading changes the form.
    public let byReading: [ReadingForm]
    /// Other forms the character is commonly written as, with no reading to
    /// tell them apart: 面 and 麵 read alike. They never change what a
    /// conversion writes, only whether it reports a guess.
    public let also: [String]

    public init(to: String, byReading: [ReadingForm] = [], also: [String] = []) {
        self.to = to
        self.byReading = byReading
        self.also = also
    }

    /// The form taken at a reading key, or `nil` where the reading changes
    /// nothing.
    public func form(atReading key: String) -> String? {
        byReading.first { $0.reading.isIdentical(to: key) }?.form
    }
}

/// The form a character takes at one reading.
public struct ReadingForm: Hashable, Sendable {
    /// The reading in numbered pinyin, as ``conversionKey(_:)`` writes it.
    public let reading: String
    /// The form written at that reading.
    public let form: String

    public init(reading: String, form: String) {
        self.reading = reading
        self.form = form
    }
}

/// One direction's character table: each character's conversion into the
/// other script.
public struct CharacterTable: Sendable {
    private var conversions: [ExactString: CharacterConversion] = [:]
    /// The characters in the order the table first listed them.
    public private(set) var characters: [String] = []

    init() {}

    /// Set a character's conversion. A character already present keeps its
    /// place, as in a JavaScript `Map`.
    mutating func set(_ character: String, _ conversion: CharacterConversion) {
        if conversions.updateValue(conversion, forKey: ExactString(character)) == nil {
            characters.append(character)
        }
    }

    /// How many characters the table converts.
    public var count: Int {
        characters.count
    }

    /// A character's conversion, or `nil` where the character is the same in
    /// both scripts.
    public subscript(character: String) -> CharacterConversion? {
        conversions[ExactString(character)]
    }

    /// The form a character takes, given the syllable it is read as.
    public func convertCharacter(_ character: String, _ syllable: Syllable?) -> String {
        guard let conversion = self[character] else {
            return character
        }
        return conversion.form(atReading: conversionKey(syllable)) ?? conversion.to
    }

    /// Whether a character's conversion depends on how it is read, or has
    /// other common forms.
    public func isAmbiguousCharacter(_ character: String) -> Bool {
        guard let conversion = self[character] else {
            return false
        }
        return !conversion.byReading.isEmpty || !conversion.also.isEmpty
    }

    /// Convert a word character by character, using the readings where it
    /// has them. Readings line up with characters by position.
    public func convertCharacters(_ word: String, _ readings: [Syllable?] = []) -> String {
        var converted = ""
        for (at, character) in toCharacters(word).enumerated() {
            converted += convertCharacter(character, readings[js: at] ?? nil)
        }
        return converted
    }
}

/// One direction's word exceptions: words whose characters alone would
/// convert them wrongly, and the form some source wrote.
public struct WordTable: Sendable {
    private var forms: [ExactString: String] = [:]
    /// The words in the order the table first listed them.
    public private(set) var words: [String] = []

    init() {}

    mutating func set(_ word: String, _ form: String) {
        if forms.updateValue(form, forKey: ExactString(word)) == nil {
            words.append(word)
        }
    }

    /// How many words the table holds.
    public var count: Int {
        words.count
    }

    /// A word's form in the other script, or `nil` where its characters
    /// convert it correctly.
    public subscript(word: String) -> String? {
        forms[ExactString(word)]
    }
}

/// The characters written in one script only, for ``detectScript(_:_:_:)``.
public struct ScriptCharacters: Sendable {
    private var members: Set<ExactString> = []
    /// The characters in the order the table first listed them.
    public private(set) var characters: [String] = []

    init() {}

    mutating func insert(_ character: String) {
        if members.insert(ExactString(character)).inserted {
            characters.append(character)
        }
    }

    /// How many characters the set holds.
    public var count: Int {
        characters.count
    }

    /// Whether the set holds a character.
    public func contains(_ character: String) -> Bool {
        members.contains(ExactString(character))
    }

    func contains(_ scalar: Unicode.Scalar) -> Bool {
        members.contains(ExactString(String(scalar)))
    }
}

/// The tables that convert between the scripts, in both directions.
///
/// A word the word tables name is converted whole. Every other character goes
/// through the character tables. Loading reads `script.map` once. The tables
/// are immutable and `Sendable`, so load them once and share the instance.
///
/// ```swift
/// let dictionary = try PinyinDictionary(tier: .standard)
/// let tables = try ScriptTables()
/// dictionary.toScript("我的头发", tables: tables, options: ScriptOptions(to: .zhHant)) // "我的頭髮"
/// ```
///
/// pinyinjs reads these with `readScriptTables`.
public final class ScriptTables: Sendable {
    /// 简体 characters and their 繁體 conversions.
    public let toTraditional: CharacterTable
    /// 繁體 characters and their 简体 conversions.
    public let toSimplified: CharacterTable
    /// 简体 words whose 繁體 form the characters would get wrong.
    public let traditionalWords: WordTable
    /// 繁體 words whose 简体 form the characters would get wrong.
    public let simplifiedWords: WordTable
    /// Characters written only in 简体.
    public let hansOnly: ScriptCharacters
    /// Characters written only in 繁體.
    public let hantOnly: ScriptCharacters

    /// Load the tables bundled with the package.
    public convenience init() throws {
        try self.init(directory: BundledData.directory)
    }

    /// Load `script.map` from a data directory laid out as pinyinjs's
    /// `data/`.
    ///
    /// The directory's `manifest.json` must state the data format this
    /// package reads, ``supportedDataFormat``.
    public convenience init(directory: URL) throws {
        _ = try DataManifest.read(in: directory)
        let url = directory.appendingPathComponent(scriptTablesFile)
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw DataError.unreadableFile(url)
        }
        self.init(read: readScriptTables(bytes: [UInt8](data)[...]))
    }

    /// Read the tables from the text of a `script.map` file.
    ///
    /// Lines with a tag this version does not know are skipped.
    public convenience init(text: String) {
        self.init(read: readScriptTables(text))
    }

    private convenience init(read: ReadScriptTables) {
        self.init(
            toTraditional: read.toTraditional,
            toSimplified: read.toSimplified,
            traditionalWords: read.traditionalWords,
            simplifiedWords: read.simplifiedWords,
            hansOnly: read.hansOnly,
            hantOnly: read.hantOnly
        )
    }

    init(
        toTraditional: CharacterTable,
        toSimplified: CharacterTable,
        traditionalWords: WordTable,
        simplifiedWords: WordTable,
        hansOnly: ScriptCharacters,
        hantOnly: ScriptCharacters
    ) {
        self.toTraditional = toTraditional
        self.toSimplified = toSimplified
        self.traditionalWords = traditionalWords
        self.simplifiedWords = simplifiedWords
        self.hansOnly = hansOnly
        self.hantOnly = hantOnly
    }

    /// The script a text is written in, by the characters these tables say
    /// belong to one script only. See ``detectScript(_:_:_:)``.
    public func detectScript(_ text: String) -> Script? {
        PinyinSwift.detectScript(text, hansOnly, hantOnly)
    }
}

/// The name of the script tables' file in a data directory.
let scriptTablesFile = "script.map"

/// The key a reading is stored under: numbered pinyin without 儿化, or the
/// empty string for no reading.
///
/// A toneless syllable keys apart from a toned one, since a source that wrote
/// no tone is no evidence about a particular one.
public func conversionKey(_ syllable: Syllable?) -> String {
    guard var syllable else {
        return ""
    }
    syllable.erhua = false
    return writeSyllable(syllable, notation: .numbers)
}

/// Every form a character is known to take, likeliest first: the default,
/// the forms at readings, then the other common forms.
public func formsOf(_ conversion: CharacterConversion?) -> [String] {
    guard let conversion else {
        return []
    }
    return uniqueExactly([conversion.to] + conversion.byReading.map(\.form) + conversion.also)
}

/// Parse a stored reading key back into a syllable. The empty key is no
/// reading.
public func readConversionKey(_ key: String) -> Syllable? {
    key.isEmpty ? nil : readSyllable(key)
}
