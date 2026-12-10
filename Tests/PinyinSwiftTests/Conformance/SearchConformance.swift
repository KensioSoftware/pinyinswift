import PinyinSwift

/// The arguments and results of the search and grading suites.
extension ConformanceRunners {
    /// The reverse index of the `full` tier, built once. The suites build
    /// theirs with `ReverseIndex.of(dictionary)` over that tier.
    static let fullReverseIndex = Result { ReverseIndex(try TestDictionaries.dictionary("full")) }

    /// The reverse index of a suite's dictionary.
    static func reverseIndex(_ dictionary: PinyinDictionary?) throws -> ReverseIndex {
        let index = try fullReverseIndex.get()
        guard index.dictionary === (try require(dictionary)) else {
            throw ArgumentError(expected: "a suite over the full tier", at: -1)
        }
        return index
    }

    /// `CandidateOptions` from their JSON form in pinyinjs. Only `limit` is
    /// used by the suites.
    static func candidateOptions(_ args: [JSONValue], _ index: Int) throws -> CandidateOptions {
        guard index < args.count else {
            return CandidateOptions()
        }
        guard case .object(let fields) = args[index] else {
            throw ArgumentError(expected: "an options object", at: index)
        }
        var options = CandidateOptions()
        for (key, value) in fields {
            guard key == "limit", let limit = value.intValue else {
                throw ArgumentError(expected: "a known option, not \(key)", at: index)
            }
            options.limit = limit
        }
        return options
    }

    /// `CheckOptions` from their JSON form in pinyinjs, where the conversion
    /// options sit beside `tones` and `spacing`.
    static func checkOptions(_ args: [JSONValue], _ index: Int) throws -> CheckOptions {
        guard index < args.count else {
            return CheckOptions()
        }
        guard case .object(var fields) = args[index] else {
            throw ArgumentError(expected: "an options object", at: index)
        }
        var options = CheckOptions()
        if let tones = fields.removeValue(forKey: "tones") {
            options.tones = try enumValue(tones, index)
        }
        if let spacing = fields.removeValue(forKey: "spacing") {
            options.spacing = try enumValue(spacing, index)
        }
        options.conversion = try self.options([.object(fields)], 0)
        return options
    }
}

extension JSONValue {
    /// A match as pinyinjs writes it, `null` for none.
    init(_ match: PinyinMatch?) {
        guard let match else {
            self = .null
            return
        }
        self = .object([
            "ranges": .array(
                match.ranges.map {
                    .object(["at": JSONValue($0.at), "length": JSONValue($0.length)])
                }
            ),
            "score": .number(match.score),
        ])
    }

    /// A check as pinyinjs writes it.
    init(_ check: PinyinCheck) {
        self = .object([
            "syllables": .array(
                check.syllables.map { one in
                    .object([
                        "verdict": .string(one.verdict.rawValue),
                        "spacing": JSONValue(one.spacing?.rawValue),
                        "isCorrect": .bool(one.isCorrect),
                        "expected": JSONValue(one.expected),
                        "actual": JSONValue(one.actual),
                        "text": .string(one.text),
                        "source": JSONValue(one.source),
                        "at": JSONValue(one.at),
                    ])
                }),
            "isCorrect": .bool(check.isCorrect),
            "score": .number(check.score),
            "reading": .array(check.reading.map { JSONValue($0) }),
        ])
    }
}
