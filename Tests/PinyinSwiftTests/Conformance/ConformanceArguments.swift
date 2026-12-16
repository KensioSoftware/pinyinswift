import PinyinSwift

/// Reading a case's JSON arguments into the Swift values the runners call
/// with.
extension ConformanceRunners {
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
            case "tonelessBu":
                options.tonelessBu = try enumValue(value, index)
            case "tonelessLocalisers":
                guard let flag = value.boolValue else {
                    throw ArgumentError(expected: "a boolean tonelessLocalisers", at: index)
                }
                options.tonelessLocalisers = flag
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
