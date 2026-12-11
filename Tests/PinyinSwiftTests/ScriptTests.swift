import Foundation
import Testing

@testable import PinyinSwift

@Suite("Script tables")
struct ScriptTests {
    @Test("Writing the bundled tables gives back the bundled file")
    func roundTrip() throws {
        let url = BundledData.directory.appendingPathComponent("script.map")
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(
            writeScriptTables(ScriptTables(text: text)).unicodeScalars.elementsEqual(
                text.unicodeScalars))
    }

    @Test("Tables loaded once can be shared between tasks")
    func sharedBetweenTasks() async throws {
        let dictionary = try PinyinDictionary(tier: .standard)
        let tables = try ScriptTables()
        let results = await withTaskGroup(of: String.self) { group in
            for _ in 0..<4 {
                group.addTask {
                    dictionary.toScript("我的头发", tables: tables, options: ScriptOptions(to: .zhHant))
                }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }
        #expect(results == Array(repeating: "我的頭髮", count: 4))
    }

    @Test("A compatibility ideograph is not looked up as the unified one")
    func compatibilityIdeograph() {
        // U+F9D1 is canonically equivalent to 六, which Swift's == accepts.
        #expect("\u{F9D1}" == "六")
        let tables = ScriptTables(text: "t\t六\t陸\nh\t六\n")
        #expect(tables.toTraditional["六"] != nil)
        #expect(tables.toTraditional["\u{F9D1}"] == nil)
        #expect(
            tables.toTraditional.convertCharacter("\u{F9D1}", nil).unicodeScalars.elementsEqual(
                "\u{F9D1}".unicodeScalars))
        #expect(!tables.hansOnly.contains("\u{F9D1}"))
    }

    @Test(
        "A variant glyph is reported as it was written",
        arguments: [ScriptTarget.zhHans, .zhHantHK])
    func variantGlyph(_ target: ScriptTarget) throws {
        let dictionary = try PinyinDictionary(tier: .standard)
        let tables = try ScriptTables()
        let pieces = dictionary.toScriptPieces(
            "麪包裏", tables: tables, options: ScriptOptions(to: target, from: .hant))
        #expect(
            pieces.choices.map { Array($0.from.unicodeScalars) }
                == ["麪", "包", "裏"].map { Array($0.unicodeScalars) })
    }

    @Test("A table reads only the tags it knows")
    func unknownTags() {
        let tables = ScriptTables(text: "t\t发\t發\tfa4=髮\nq\t发\t發\nw\t一见钟情\t一見鍾情\n\nh\t们\n")
        #expect(tables.toTraditional.count == 1)
        #expect(tables.toTraditional.convertCharacter("发", readSyllable("fa4")) == "髮")
        #expect(tables.toTraditional.convertCharacter("发", nil) == "發")
        #expect(tables.toTraditional.isAmbiguousCharacter("发"))
        #expect(tables.traditionalWords["一见钟情"] == "一見鍾情")
        #expect(tables.detectScript("我们") == .hans)
        #expect(tables.toSimplified.count == 0)
    }
}
