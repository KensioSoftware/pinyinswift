import PinyinSwift
import Testing

@Suite("README examples")
struct ReadmeTests {
    @Test("The syllable examples give what the README says")
    func syllableExamples() throws {
        #expect(readSyllable("jiù") == Syllable(initial: .j, final: .iou, tone: .fourth))
        #expect(writeSyllable(try #require(readSyllable("lv3"))) == "lǚ")
        #expect(splitSyllables("Xī'ānshì") == ["Xī", "ān", "shì"])
        #expect(stripToneMarks("nǚ") == "nü")
    }

    @Test("The conversion examples give what the README says")
    func conversionExamples() throws {
        let dictionary = try PinyinDictionary(tier: .standard)
        #expect(dictionary.convert("我们去银行。") == "Wǒmen qù yínháng.")
        #expect(dictionary.convert("你好", options: ConvertOptions(notation: .numbers)) == "ni3 hao3")
        #expect(dictionary.segment("你好").map(\.text) == ["你", "好"])
        #expect(dictionary.segment("你好").map(\.at) == [0, 1])
        let hint = try ReadingHint(word: "太长", reading: "tài cháng")
        #expect(
            dictionary.convert("这篇文章不太长。", options: ConvertOptions(readings: [hint]))
                == "Zhè piān wénzhāng bú tài cháng.")
    }
}

@Suite("README numeral examples")
struct ReadmeNumeralTests {
    @Test("The numeral examples give what the README says")
    func numeralExamples() throws {
        #expect(numeralHanzi(2026) == "两千零二十六")
        #expect(numeralHanzi("2026", options: NumeralOptions(style: .digits)) == "二〇二六")
        #expect(numeralHanzi(2, options: NumeralOptions(counts: true)) == "两")
        #expect(percentHanzi(95) == "百分之九十五")
        #expect(fractionHanzi(3, 4) == "四分之三")
        let reading = try #require(
            readNumeral("110", options: NumeralOptions(style: .digits, yao: true)))
        #expect(reading.map { writeSyllable($0) } == ["yāo", "yāo", "líng"])
    }
}

@Suite("README script examples")
struct ReadmeScriptTests {
    @Test("The script examples give what the README says")
    func scriptExamples() throws {
        let dictionary = try PinyinDictionary(tier: .standard)
        let tables = try ScriptTables()
        #expect(
            dictionary.toScript("我的头发", tables: tables, options: ScriptOptions(to: .zhHant))
                == "我的頭髮")
        #expect(
            dictionary.toScript("出发", tables: tables, options: ScriptOptions(to: .zhHant)) == "出發")
        #expect(
            dictionary.toScript("面包里", tables: tables, options: ScriptOptions(to: .zhHantHK))
                == "麪包裏")
        #expect(dictionary.toScript("乾隆皇帝", tables: tables) == "乾隆皇帝")
        let pieces = dictionary.toScriptPieces(
            "我的头发", tables: tables, options: ScriptOptions(to: .zhHant))
        #expect(
            pieces.choices[3]
                == ScriptChoice(from: "发", to: "髮", evidence: .reading, alternatives: ["發"]))
    }
}

@Suite("README transcription examples")
struct ReadmeTranscriptionTests {
    @Test("The transcription examples give what the README says")
    func transcriptionExamples() throws {
        let dictionary = try PinyinDictionary(tier: .standard)
        #expect(dictionary.toTranscription("你好", system: .bopomofo) == "ㄋㄧˇ ㄏㄠˇ")
        #expect(dictionary.convertToWadeGiles("我们去银行。") == "Wo³-mên⁵ ch'ü⁴ yin²-hang².")
        #expect(
            dictionary.convertToWadeGiles("我们去银行。", options: ConvertOptions(notation: .plain))
                == "Wo-mên ch'ü yin-hang.")
        let jiu = try #require(readSyllable("jiù"))
        #expect(writeBopomofo(jiu) == "ㄐㄧㄡˋ")
        #expect(writeWadeGiles(jiu) == "chiu⁴")
        #expect(writeYale(jiu) == "jyòu")
        #expect(writeGwoyeu(jiu) == "jiow")
        #expect(writeIpa(jiu) == "tɕiou˥˩")
        #expect(readWadeGiles("hsüeh²") == [Syllable(initial: .x, final: .üe, tone: .second)])
        #expect(readBopomofo("ㄐㄧㄡˋ") == jiu)
    }
}

@Suite("README search examples")
struct ReadmeSearchTests {
    @Test("The search and grading examples give what the README says")
    func searchExamples() throws {
        let dictionary = try PinyinDictionary(tier: .standard)
        #expect(dictionary.match("bjdx", in: "北京大学")?.ranges == [MatchRange(at: 0, length: 4)])
        #expect(
            dictionary.check("bei3jing3", against: "北京").syllables.map(\.verdict)
                == [.correct, .tone])
        let index = ReverseIndex(dictionary)
        #expect(index.candidates(for: "yinhang").prefix(2) == ["銀行", "银行"])
        #expect(index.homophones(of: "长城").first == "長城")
        #expect(foldReading("Rèn'shí") == "renshi")
    }
}
