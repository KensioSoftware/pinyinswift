import Testing

import PinyinSwift

@Suite("README examples")
struct ReadmeTests {
    @Test("The syllable examples give what the README says")
    func syllableExamples() throws {
        #expect(readSyllable("jiù") == Syllable(initial: .j, final: .iou, tone: .fourth))
        #expect(writeSyllable(try #require(readSyllable("lv3"))) == "lǚ")
        #expect(splitSyllables("Xī'ānshì") == ["Xī", "ān", "shì"])
        #expect(stripToneMarks("nǚ") == "nü")
    }
}
