import PinyinSwift

/// Runs one case of a suite: the case's arguments in, the Swift result out as
/// the JSON pinyinjs would have written.
typealias ConformanceRunner = @Sendable ([JSONValue]) throws -> JSONValue

/// The Swift call behind each ported suite, by suite name.
///
/// A suite missing from here is reported as skipped. Positions in outputs are
/// UTF-16 offsets in the file, so a runner for an API that counts in other
/// units converts before returning.
enum ConformanceRunners {
    static let bySuite: [String: ConformanceRunner] = [
        "writeSyllable-marks": { args in
            .string(writeSyllable(try syllable(args, 0), notation: .marks))
        },
        "writeSyllable-numbers": { args in
            .string(writeSyllable(try syllable(args, 0), notation: .numbers))
        },
        "writeSyllable-superscript": { args in
            .string(writeSyllable(try syllable(args, 0), notation: .superscript))
        },
        "writeSyllable-none": { args in
            .string(writeSyllable(try syllable(args, 0), notation: .plain))
        },
        "readSyllable": { args in
            JSONValue(readSyllable(try string(args, 0)))
        },
        "readSyllable-numbers": { args in
            JSONValue(readSyllable(try string(args, 0)))
        },
        "stripToneMarks": { args in
            .string(stripToneMarks(try string(args, 0)))
        },
        "toneFromMarks": { args in
            JSONValue(toneFromMarks(try string(args, 0))?.rawValue)
        },
        "splitSyllables": { args in
            JSONValue(splitSyllables(try string(args, 0)))
        },
    ]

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
