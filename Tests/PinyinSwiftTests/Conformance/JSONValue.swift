import Foundation

/// A JSON value, compared the way the conformance file asks.
///
/// Strings are equal when their Unicode scalars are equal. Swift's own `==`
/// on `String` treats canonically equivalent strings as equal, and would pass
/// `ǎ` written as one scalar against `a` followed by U+030C. Numbers are
/// doubles. `null` stands for JavaScript's `undefined` as well as its `null`.
/// A property that pinyinjs left out is missing from an object, and an object
/// with a property set to `null` differs from one without that property.
enum JSONValue: Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])
}

extension JSONValue: Equatable {
    static func == (lhs: JSONValue, rhs: JSONValue) -> Bool {
        switch (lhs, rhs) {
        case (.null, .null):
            true
        case (.bool(let left), .bool(let right)):
            left == right
        case (.number(let left), .number(let right)):
            left == right
        case (.string(let left), .string(let right)):
            left.unicodeScalars.elementsEqual(right.unicodeScalars)
        case (.array(let left), .array(let right)):
            left == right
        case (.object(let left), .object(let right)):
            left.count == right.count
                && left.allSatisfy { key, value in right[key] == value }
        default:
            false
        }
    }
}

extension JSONValue: Decodable {
    init(from decoder: any Decoder) throws {
        if let container = try? decoder.container(keyedBy: AnyKey.self) {
            var object: [String: JSONValue] = [:]
            for key in container.allKeys {
                object[key.stringValue] = try container.decode(JSONValue.self, forKey: key)
            }
            self = .object(object)
            return
        }
        if var container = try? decoder.unkeyedContainer() {
            var array: [JSONValue] = []
            while !container.isAtEnd {
                array.append(try container.decode(JSONValue.self))
            }
            self = .array(array)
            return
        }
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else {
            self = .string(try container.decode(String.self))
        }
    }

    private struct AnyKey: CodingKey {
        let stringValue: String
        let intValue: Int? = nil

        init(stringValue: String) {
            self.stringValue = stringValue
        }

        init?(intValue: Int) {
            nil
        }
    }
}

extension JSONValue: CustomStringConvertible {
    /// The value as compact JSON, with object keys sorted, for failure
    /// messages.
    var description: String {
        switch self {
        case .null:
            "null"
        case .bool(let value):
            String(value)
        case .number(let value):
            // The ternary gives the case's String, so this is a false positive.
            // swiftlint:disable:next void_function_in_ternary
            value.rounded() == value && abs(value) < 1e15 ? String(Int(value)) : String(value)
        case .string(let value):
            Self.quote(value)
        case .array(let values):
            "[" + values.map(\.description).joined(separator: ",") + "]"
        case .object(let fields):
            "{"
                + fields.keys.sorted()
                .map { Self.quote($0) + ":" + fields[$0]!.description }
                .joined(separator: ",")
                + "}"
        }
    }

    /// A string as a JSON literal, with any scalar outside printable ASCII
    /// written as an escape so that combining marks show.
    private static func quote(_ text: String) -> String {
        var quoted = "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"": quoted += "\\\""
            case "\\": quoted += "\\\\"
            case " "..."~": quoted.unicodeScalars.append(scalar)
            default:
                for unit in String(scalar).utf16 {
                    quoted += String(format: "\\u%04x", unit)
                }
            }
        }
        return quoted + "\""
    }
}

// Shorthands for building expected-shaped values from Swift results.
extension JSONValue {
    init(_ text: String?) {
        self = text.map(JSONValue.string) ?? .null
    }

    init(_ number: Int?) {
        self = number.map { .number(Double($0)) } ?? .null
    }

    init(_ texts: [String]?) {
        self = texts.map { .array($0.map(JSONValue.string)) } ?? .null
    }

    /// The field of an object, or `nil` if the value is no object or lacks it.
    subscript(key: String) -> JSONValue? {
        guard case .object(let fields) = self else {
            return nil
        }
        return fields[key]
    }

    var stringValue: String? {
        guard case .string(let value) = self else {
            return nil
        }
        return value
    }

    var intValue: Int? {
        guard case .number(let value) = self, let int = Int(exactly: value) else {
            return nil
        }
        return int
    }

    var boolValue: Bool? {
        guard case .bool(let value) = self else {
            return nil
        }
        return value
    }
}
