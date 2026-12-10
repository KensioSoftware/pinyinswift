import PinyinSwift

/// Runs one case of a suite: the case's arguments in, the Swift result out as
/// the JSON pinyinjs would have written.
///
/// A suite that names a tier is given that tier's dictionary. The others are
/// given `nil`.
typealias ConformanceRunner =
    @Sendable (_ args: [JSONValue], _ dictionary: PinyinDictionary?)
    throws -> JSONValue

/// The Swift call behind each ported suite, by suite name.
///
/// A suite missing from here and from ``excluded`` is reported as unported. Positions in outputs
/// count Unicode code points, the same unit as indices into a Swift string's
/// `unicodeScalars`.
enum ConformanceRunners {
    /// The suites of pinyinjs features that pinyinswift leaves out on purpose.
    /// The README's Scope section gives the reasons.
    static let excluded: Set<String> = ["slug", "convertToHtml"]

    static let bySuite: [String: ConformanceRunner] = [
        "writeSyllable-marks": { args, _ in
            .string(writeSyllable(try syllable(args, 0), notation: .marks))
        },
        "writeSyllable-numbers": { args, _ in
            .string(writeSyllable(try syllable(args, 0), notation: .numbers))
        },
        "writeSyllable-superscript": { args, _ in
            .string(writeSyllable(try syllable(args, 0), notation: .superscript))
        },
        "writeSyllable-none": { args, _ in
            .string(writeSyllable(try syllable(args, 0), notation: .plain))
        },
        "writeWadeGiles": { args, _ in
            .string(writeWadeGiles(try syllable(args, 0)))
        },
        "readWadeGiles": { args, _ in
            .array(readWadeGiles(try string(args, 0)).map { JSONValue($0) })
        },
        "readSyllable": { args, _ in
            JSONValue(readSyllable(try string(args, 0)))
        },
        "readSyllable-numbers": { args, _ in
            JSONValue(readSyllable(try string(args, 0)))
        },
        "writeGwoyeu": { args, _ in
            .string(writeGwoyeu(try syllable(args, 0)))
        },
        "readGwoyeu": { args, _ in
            .array(readGwoyeu(try string(args, 0)).map { JSONValue($0) })
        },
        "writeYale": { args, _ in
            .string(writeYale(try syllable(args, 0)))
        },
        "readYale": { args, _ in
            .array(readYale(try string(args, 0)).map { JSONValue($0) })
        },
        "writeIpa": { args, _ in
            .string(writeIpa(try syllable(args, 0)))
        },
        "readIpa": { args, _ in
            .array(readIpa(try string(args, 0)).map { JSONValue($0) })
        },
        "stripToneMarks": { args, _ in
            .string(stripToneMarks(try string(args, 0)))
        },
        "toneFromMarks": { args, _ in
            JSONValue(toneFromMarks(try string(args, 0))?.rawValue)
        },
        "splitSyllables": { args, _ in
            JSONValue(splitSyllables(try string(args, 0)))
        },
        "writeBopomofo": { args, _ in
            .string(writeBopomofo(try syllable(args, 0)))
        },
        "readBopomofo": { args, _ in
            JSONValue(readBopomofo(try string(args, 0)))
        },
        "convertToWadeGiles": { args, dictionary in
            .string(
                try require(dictionary).convertToWadeGiles(
                    try string(args, 0), options: try options(args, 1)))
        },
        "toTranscription": { args, dictionary in
            guard let system = transcriptionSystemNamed(try string(args, 1)) else {
                throw ArgumentError(expected: "a transcription system's name", at: 1)
            }
            return .string(
                try require(dictionary).toTranscription(try string(args, 0), system: system))
        },
        "convert": { args, dictionary in
            .string(
                try require(dictionary).convert(try string(args, 0), options: try options(args, 1)))
        },
        "convert-core": { args, dictionary in
            .string(
                try require(dictionary).convert(try string(args, 0), options: try options(args, 1)))
        },
        "convert-standard": { args, dictionary in
            .string(
                try require(dictionary).convert(try string(args, 0), options: try options(args, 1)))
        },
        "convert-words-core": { args, dictionary in
            .string(try require(dictionary).convert(try string(args, 0)))
        },
        "convert-words-standard": { args, dictionary in
            .string(try require(dictionary).convert(try string(args, 0)))
        },
        "convert-words-full": { args, dictionary in
            .string(try require(dictionary).convert(try string(args, 0)))
        },
        "convertGreedily": { args, dictionary in
            .string(try require(dictionary).convertGreedily(try string(args, 0)))
        },
        "segment": { args, dictionary in
            .array(try require(dictionary).segment(try string(args, 0)).map(JSONValue.init))
        },
        "toScript": { args, dictionary in
            .string(
                try require(dictionary).toScript(
                    try string(args, 0), tables: try scriptTables.get(),
                    options: try scriptOptions(args, 1)))
        },
        "toScript-words": { args, dictionary in
            .string(
                try require(dictionary).toScript(
                    try string(args, 0), tables: try scriptTables.get(),
                    options: try scriptOptions(args, 1)))
        },
        "toScriptPieces": { args, dictionary in
            JSONValue(
                try require(dictionary).toScriptPieces(
                    try string(args, 0), tables: try scriptTables.get(),
                    options: try scriptOptions(args, 1)))
        },
        "numeralHanzi": { args, _ in
            JSONValue(numeralHanzi(try string(args, 0), options: try numeralOptions(args, 1)))
        },
        "readNumeral": { args, _ in
            let reading = readNumeral(try string(args, 0), options: try numeralOptions(args, 1))
            return reading.map { .array($0.map { JSONValue($0) }) } ?? .null
        },
        "percentHanzi": { args, _ in
            JSONValue(percentHanzi(try string(args, 0), options: try numeralOptions(args, 1)))
        },
        "fractionHanzi": { args, _ in
            JSONValue(
                fractionHanzi(
                    try string(args, 0), try string(args, 1), options: try numeralOptions(args, 2)))
        },
    ]

    /// A `NumeralOptions` from its JSON form in pinyinjs.
    static func numeralOptions(_ args: [JSONValue], _ index: Int) throws -> NumeralOptions {
        guard index < args.count else {
            return NumeralOptions()
        }
        guard case .object(let fields) = args[index] else {
            throw ArgumentError(expected: "an options object", at: index)
        }
        var options = NumeralOptions()
        for (key, value) in fields {
            switch key {
            case "liang":
                options.liang = try enumValue(value, index)
            case "style":
                options.style = try enumValue(value, index)
            case "zero":
                options.zero = try enumValue(value, index)
            case "counts", "yao":
                guard let flag = value.boolValue else {
                    throw ArgumentError(expected: "a boolean \(key)", at: index)
                }
                if key == "counts" {
                    options.counts = flag
                } else {
                    options.yao = flag
                }
            default:
                throw ArgumentError(expected: "a known option, not \(key)", at: index)
            }
        }
        return options
    }

    /// The bundled script tables, loaded once.
    static let scriptTables = Result { try ScriptTables() }

    /// A `ScriptOptions` from its JSON form in pinyinjs.
    static func scriptOptions(_ args: [JSONValue], _ index: Int) throws -> ScriptOptions {
        guard index < args.count else {
            return ScriptOptions()
        }
        guard case .object(let fields) = args[index] else {
            throw ArgumentError(expected: "an options object", at: index)
        }
        var options = ScriptOptions()
        for (key, value) in fields {
            switch key {
            case "to":
                options.to = try enumValue(value, index)
            case "from":
                options.from = try enumValue(value, index) as Script
            default:
                throw ArgumentError(expected: "a known option, not \(key)", at: index)
            }
        }
        return options
    }

    static func require(_ dictionary: PinyinDictionary?) throws -> PinyinDictionary {
        guard let dictionary else {
            throw ArgumentError(expected: "a suite with a tier", at: -1)
        }
        return dictionary
    }

    /// A `ConvertOptions` from its JSON form in pinyinjs, or the defaults
    /// where the argument is absent.
    static func options(_ args: [JSONValue], _ index: Int) throws -> ConvertOptions {
        guard index < args.count else {
            return ConvertOptions()
        }
        guard case .object(let fields) = args[index] else {
            throw ArgumentError(expected: "an options object", at: index)
        }
        var options = ConvertOptions()
        for (key, value) in fields {
            switch key {
            case "locale":
                options.locale = try enumValue(value, index)
            case "notation":
                options.notation = try enumValue(value, index)
            case "apostrophe":
                options.apostrophe = try enumValue(value, index)
            case "capitals":
                options.capitals = try enumValue(value, index)
            case "punctuation":
                options.punctuation = try enumValue(value, index)
            case "numbers":
                options.numbers = try enumValue(value, index)
            case "grouping":
                guard let flag = value.boolValue else {
                    throw ArgumentError(expected: "a boolean grouping", at: index)
                }
                options.grouping = flag
            case "sandhi":
                if let yiBu = value["yiBu"]?.boolValue {
                    options.sandhi.yiBu = yiBu
                }
                if let thirdTone = value["thirdTone"]?.boolValue {
                    options.sandhi.thirdTone = thirdTone
                }
            case "readings":
                options.readings = try hints(value, index)
            default:
                throw ArgumentError(expected: "a known option, not \(key)", at: index)
            }
        }
        return options
    }

    /// Reading hints from either of pinyinjs's forms: a record of words to
    /// readings, or a list of `{ word, reading }` and `{ at, reading }`.
    static func hints(_ value: JSONValue, _ index: Int) throws -> [ReadingHint] {
        switch value {
        case .object(let record):
            return try record.keys.sorted().map { word in
                guard let reading = record[word]?.stringValue else {
                    throw ArgumentError(expected: "a reading for \(word)", at: index)
                }
                return try ReadingHint(word: word, reading: reading)
            }
        case .array(let list):
            return try list.map { hint in
                guard let reading = hint["reading"]?.stringValue else {
                    throw ArgumentError(expected: "a hint with a reading", at: index)
                }
                if let word = hint["word"]?.stringValue {
                    return try ReadingHint(word: word, reading: reading)
                }
                guard let at = hint["at"]?.intValue else {
                    throw ArgumentError(expected: "a hint with a word or a position", at: index)
                }
                return try ReadingHint(at: at, reading: reading)
            }
        default:
            throw ArgumentError(expected: "reading hints", at: index)
        }
    }

    static func enumValue<Value: RawRepresentable>(_ value: JSONValue, _ index: Int) throws -> Value
    where Value.RawValue == String {
        guard let text = value.stringValue, let parsed = Value(rawValue: text) else {
            throw ArgumentError(expected: "one of the option's values, not \(value)", at: index)
        }
        return parsed
    }

    static func string(_ args: [JSONValue], _ index: Int) throws -> String {
        guard index < args.count, let value = args[index].stringValue else {
            throw ArgumentError(expected: "a string", at: index)
        }
        return value
    }

    static func syllable(_ args: [JSONValue], _ index: Int) throws -> Syllable {
        guard index < args.count, let value = Syllable(json: args[index]) else {
            throw ArgumentError(expected: "a syllable", at: index)
        }
        return value
    }
}

struct ArgumentError: Error, CustomStringConvertible {
    let expected: String
    let at: Int

    var description: String {
        "argument \(at) is not \(expected)"
    }
}

extension Syllable {
    /// A syllable from its JSON form in pinyinjs.
    init?(json: JSONValue) {
        guard let initialText = json["initial"]?.stringValue,
            let initial = Initial(rawValue: initialText),
            let finalText = json["final"]?.stringValue,
            let final = Final(rawValue: finalText)
        else {
            return nil
        }
        let tone = json["tone"]?.intValue.flatMap(Tone.init(rawValue:))
        let originalTone = json["originalTone"]?.intValue.flatMap(Tone.init(rawValue:))
        self.init(
            initial: initial,
            final: final,
            tone: tone,
            erhua: json["erhua"]?.boolValue ?? false,
            originalTone: originalTone
        )
    }
}

extension JSONValue {
    /// A script conversion as pinyinjs writes it.
    init(_ conversion: ScriptConversion) {
        self = .object([
            "text": .string(conversion.text),
            "choices": .array(
                conversion.choices.map { choice in
                    .object([
                        "from": .string(choice.from),
                        "to": .string(choice.to),
                        "evidence": .string(choice.evidence.rawValue),
                        "alternatives": .array(choice.alternatives.map { .string($0) }),
                    ])
                }),
        ])
    }

    /// A segment as pinyinjs writes it.
    init(_ segment: Segment) {
        self = .object([
            "text": .string(segment.text),
            "at": JSONValue(segment.at),
            "reading": .array(segment.reading.map { JSONValue($0) }),
            "partOfSpeech": .string(segment.partOfSpeech),
            "isProperNoun": .bool(segment.isProperNoun),
            "isKnown": .bool(segment.isKnown),
        ])
    }

    /// A syllable as pinyinjs writes it.
    ///
    /// `tone` is always present, `null` when no tone was written. `erhua` and
    /// `originalTone` appear only when set.
    init(_ syllable: Syllable?) {
        guard let syllable else {
            self = .null
            return
        }
        var fields: [String: JSONValue] = [
            "initial": .string(syllable.initial.rawValue),
            "final": .string(syllable.final.rawValue),
            "tone": JSONValue(syllable.tone?.rawValue),
        ]
        if syllable.erhua {
            fields["erhua"] = .bool(true)
        }
        if let originalTone = syllable.originalTone {
            fields["originalTone"] = JSONValue(originalTone.rawValue)
        }
        self = .object(fields)
    }
}
