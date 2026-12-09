import Foundation
import Testing

@Suite("Comparing conformance outputs")
struct JSONValueTests {
    private func decode(_ json: String) throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: Data(json.utf8))
    }

    @Test("A precomposed letter differs from its decomposed form")
    func comparesScalars() {
        #expect(JSONValue.string("\u{01CE}") != .string("a\u{030C}"))
        #expect(JSONValue.string("\u{01CE}") == .string("\u{01CE}"))
    }

    @Test("A property set to null differs from a missing property")
    func nullIsNotMissing() throws {
        #expect(try decode(#"{"tone":null}"#) != decode("{}"))
        #expect(try decode(#"{"tone":null}"#) == .object(["tone": .null]))
    }

    @Test("Booleans and numbers decode as themselves")
    func booleansAndNumbers() throws {
        #expect(try decode("[true,1,1.5]") == .array([.bool(true), .number(1), .number(1.5)]))
        #expect(try decode("1") != .bool(true))
    }

    @Test("Object key order does not matter")
    func objectKeyOrder() throws {
        #expect(try decode(#"{"a":1,"b":2}"#) == decode(#"{"b":2,"a":1}"#))
    }
}
