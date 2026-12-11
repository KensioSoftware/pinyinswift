import Testing

@testable import PinyinSwift

@Suite("Answering a pinyin query with hanzi")
struct CandidatesTests {
    private static let index = Result { ReverseIndex(try PinyinDictionary(tier: .standard)) }

    @Test("A word whose 儿化 syllable is not the last is found")
    func innerErhua() throws {
        let index = try Self.index.get()
        #expect(index.candidates(for: "jinge").contains("今儿个"))
        #expect(index.candidates(for: "jinrge").contains("今儿个"))
        // The r tried inside a query has to be the 儿化 one. `buan` reaches the
        // `buran` group, and 不然 is read rán, so it stays out.
        let buan = index.candidates(for: "buan")
        #expect(buan.contains("不安"))
        #expect(!buan.contains("不然"))
    }

    @Test("A query longer than any reading finds nothing")
    func longQuery() throws {
        let index = try Self.index.get()
        #expect(index.candidates(for: String(repeating: "shi", count: 4000)).isEmpty)
    }

    @Test("A limit of zero or less finds nothing")
    func emptyLimit() throws {
        let index = try Self.index.get()
        #expect(index.candidates(for: "shi", options: CandidateOptions(limit: 0)).isEmpty)
        #expect(index.candidates(for: "shi", options: CandidateOptions(limit: -1)).isEmpty)
    }

    @Test("The index knows how long its longest key is")
    func longestKey() {
        let keys = ["shi", "yinhang"]
        #expect(KeyIndex(keys: keys).longestKeyLength == "yinhang".count)
        #expect(KeyIndex(keys: []).longestKeyLength == 0)
    }
}
