import Testing

@testable import PinyinSwift

@Suite("Tokenising pinyin for scoring")
struct TokeniseTests {
    @Test("A decomposed tone mark at the end of a word is kept")
    func decomposedToneMark() {
        let syllables = tokenisePinyin("ma\u{300}.").syllables
        #expect(syllables.map { Array($0.unicodeScalars) } == [Array("ma\u{300}".unicodeScalars)])
    }

    @Test("The colon that writes ü is kept")
    func umlautColon() {
        #expect(tokenisePinyin("nu: lu:,").syllables == ["nu:", "lu:"])
        #expect(tokenisePinyin("hao:").syllables == ["hao"])
    }

    @Test("Punctuation at either end of a word is dropped")
    func punctuation() {
        #expect(tokenisePinyin("“hǎo”").syllables == ["hǎo"])
        #expect(tokenisePinyin("hao3.").syllables == ["hao3"])
    }

    @Test("A typed decomposed tone mark is graded with its tone")
    func checkedDecomposedToneMark() throws {
        let dictionary = try PinyinDictionary(tier: .core)
        let check = dictionary.check("ma\u{30C}.", against: "马")
        #expect(check.isCorrect)
        #expect(check.syllables.map(\.verdict) == [.correct])
    }
}
