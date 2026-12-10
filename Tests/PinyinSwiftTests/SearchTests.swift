import PinyinSwift
import Testing

@Suite("Search and grading on long input")
struct SearchTests {
    @Test("A match crosses a long run of text that is not Han")
    func longCrossing() throws {
        let dictionary = try PinyinDictionary(tier: .core)
        let gap = 50_000
        let haystack = "北" + String(repeating: ".", count: gap) + "京"
        let found = try #require(dictionary.match("bj", in: haystack))
        #expect(found.ranges == [MatchRange(at: 0, length: 1), MatchRange(at: gap + 1, length: 1)])
        #expect(dictionary.match("bb", in: haystack) == nil)
    }

    @Test("A long correct answer is checked without a quadratic table")
    func longCorrectAnswer() throws {
        let dictionary = try PinyinDictionary(tier: .core)
        let count = 5_000
        let check = dictionary.check(
            String(repeating: "ni3 ", count: count),
            against: String(repeating: "你，", count: count))
        #expect(check.syllables.count == count)
        #expect(check.isCorrect)
    }
}
