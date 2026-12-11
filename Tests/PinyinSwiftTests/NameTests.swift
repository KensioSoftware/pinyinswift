import PinyinSwift
import Testing

@Suite("Writing personal names")
struct NameTests {
    private static let dictionary = Result { try PinyinDictionary(tier: .standard) }

    @Test("A surname and a given name before a title are written apart")
    func titledName() throws {
        let dictionary = try Self.dictionary.get()
        #expect(dictionary.convert("李民先生") == "Lǐ Mín xiānsheng")
        #expect(dictionary.convert("王小明同学") == "Wáng Xiǎomíng tóngxué")
    }

    @Test("A person CC-CEDICT alone lists is divided after the surname")
    func untaggedPerson() throws {
        let dictionary = try Self.dictionary.get()
        #expect(dictionary.convert("左宗棠") == "Zuǒ Zōngtáng")
    }
}
