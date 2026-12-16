import PinyinSwift
import Testing

@Suite("Writing readings inline")
struct InlineTests {
    private static let dictionary = Result { try PinyinDictionary(tier: .standard) }

    /// Add readings to a text with the standard tier.
    private func inline(_ text: String, options: InlineOptions = InlineOptions()) throws -> String {
        try Self.dictionary.get().convertInline(text, options: options)
    }

    @Test("The reading is written in brackets after the hanzi")
    func readingAfter() throws {
        #expect(try inline("银行 bank") == "银行 (yínháng) bank")
    }

    @Test("List formatting and line breaks are left as they were")
    func listFormatting() throws {
        #expect(try inline(" - 一 one\n - 大 big\n") == " - 一 (yī) one\n - 大 (dà) big\n")
    }

    @Test("Text with no Chinese in it is untouched")
    func noChinese() throws {
        #expect(try inline("\"zero\", 2024 & <b>") == "\"zero\", 2024 & <b>")
    }

    @Test("Each stretch of hanzi gets a reading")
    func eachStretch() throws {
        #expect(
            try inline("银行 \"bank\" and 北京 \"Beijing\"")
                == "银行 (yínháng) \"bank\" and 北京 (Běijīng) \"Beijing\"")
    }

    @Test("Chinese punctuation stays inside the stretch it divides")
    func punctuationInside() throws {
        #expect(try inline("银行，北京 are words") == "银行，北京 (yínháng, Běijīng) are words")
    }

    @Test("Each sentence of a longer stretch gets a reading")
    func eachSentence() throws {
        #expect(
            try inline("北京大。银行好！") == "北京大。 (Běijīng dà.) 银行好！ (Yínháng hǎo!)")
    }

    @Test("A number after the last sentence stays with that sentence")
    func numberAfterLastSentence() throws {
        #expect(try inline("银行好。1") == "银行好。1 (Yínháng hǎo. Yī)")
    }

    @Test("A number between sentences stays with the sentence before it")
    func numberBetweenSentences() throws {
        #expect(try inline("银行。1。北京") == "银行。1。 (Yínháng. Yī.) 北京 (Běijīng)")
    }

    @Test("A number at the start of a stretch is read with the sentence after it")
    func numberAtStart() throws {
        #expect(try inline("1。银行") == "1。银行 (Yī. Yínháng)")
    }

    @Test("A full stop after the hanzi stays in the English")
    func fullStopOutside() throws {
        #expect(try inline("It is 北京.") == "It is 北京 (Běijīng).")
    }

    @Test("A closing quote stays with the sentence it closes")
    func closingQuoteWithSentence() throws {
        #expect(try inline("“银行。”北京大。") == "“银行。” (Yínháng.) 北京大。 (Běijīng dà.)")
    }

    @Test("A stretch wrapped in quotes is read inside them")
    func insideQuotes() throws {
        #expect(
            try inline("the word “银行” means bank") == "the word “银行” (yínháng) means bank")
    }

    @Test("Each sentence of a quotation is read without its quotes")
    func quotationSentences() throws {
        #expect(
            try inline("she said “北京大。银行好！” and left")
                == "she said “北京大。 (Běijīng dà.) 银行好！” (Yínháng hǎo!) and left")
    }

    @Test(
        "The sentences inside a pair of marks are read without the marks",
        arguments: [("「", "」"), ("『", "』"), ("‘", "’"), ("（", "）")])
    func sentencesInsidePair(open: String, close: String) throws {
        #expect(
            try inline("\(open)北京大。银行好！\(close)")
                == "\(open)北京大。 (Běijīng dà.) 银行好！\(close) (Yínháng hǎo!)")
    }

    @Test("The quotes of a quotation inside a stretch stay out of its readings")
    func quotationInsideStretch() throws {
        #expect(
            try inline("北京：“银行大。银行好！”一。")
                == "北京：“银行大。 (Běijīng: Yínháng dà.) 银行好！” (Yínháng hǎo!) 一。 (Yī.)")
    }

    @Test("A quote with no partner in the stretch stays out of the reading")
    func loneQuote() throws {
        #expect(try inline("北京“银行") == "北京“银行 (Běijīng yínháng)")
    }

    @Test("The readings of a quotation are not written twice")
    func quotationIdempotent() throws {
        for text in ["she said “北京大。银行好！” and left", "北京：“银行大。银行好！”一。"] {
            let once = try inline(text)
            #expect(try inline(once) == once)
        }
    }

    @Test("A quote stays outside a stretch it does not close")
    func quoteNotClosed() throws {
        #expect(try inline("“银行 is bank”") == "“银行 (yínháng) is bank”")
    }

    @Test("A closing quote stays outside once its opener is closed")
    func closingQuoteAfterClosed() throws {
        #expect(try inline("“银行”北京” is") == "“银行”北京 (“yínháng” Běijīng)” is")
    }

    @Test("A stretch starts after a mark that cannot start one")
    func startAfterMark() throws {
        #expect(try inline("、北京") == "、北京 (Běijīng)")
    }

    @Test("An apostrophe after the hanzi stays in the English")
    func apostropheOutside() throws {
        #expect(try inline("北京’s size") == "北京 (Běijīng)’s size")
    }

    @Test("Digits written against the hanzi are read with them")
    func digitsAgainstHanzi() throws {
        #expect(try inline("buy 1个 now") == "buy 1个 (yī gè) now")
    }

    @Test("Hanzi the dictionary cannot read get no brackets, and a second run changes nothing")
    func unreadable() throws {
        // Given a character the dictionary has no reading for
        let texts = ["𠀀", "x 𠀀 y", "𠀀银行"]

        // When each is converted, and the result converted again
        let once = try texts.map { try inline($0) }
        let twice = try once.map { try inline($0) }

        // Then it gains no brackets of its own, and a second run changes nothing
        #expect(once == ["𠀀", "x 𠀀 y", "𠀀银行 (𠀀 yínháng)"])
        #expect(twice == once)
    }

    @Test("Latin letters end a stretch, because a conversion would run them together")
    func latinLettersEnd() throws {
        #expect(try inline("银行ATM北京") == "银行 (yínháng) ATM北京 (Běijīng)")
    }

    @Test("Fullwidth Latin letters end a stretch too")
    func fullwidthLettersEnd() throws {
        #expect(try inline("银Ａ北京") == "银 (yín) Ａ北京 (Běijīng)")
    }

    @Test("A Markdown mark stays against the bracket")
    func markdownMark() throws {
        #expect(try inline("**银行** is bank") == "**银行 (yínháng)** is bank")
    }

    @Test("Text that already has its reading does not get it twice")
    func alreadyRead() throws {
        #expect(try inline("银行 (yínháng) bank") == "银行 (yínháng) bank")
    }

    @Test("The reading is written in the system asked for")
    func transcription() throws {
        #expect(
            try inline("银 is silver", options: InlineOptions(transcription: .bopomofo))
                == "银 (ㄧㄣˊ) is silver")
    }

    @Test("The conversion options are passed on to the reading")
    func conversionOptions() throws {
        #expect(
            try inline(
                "银行 bank", options: InlineOptions(conversion: ConvertOptions(notation: .numbers)))
                == "银行 (yin2hang2) bank")
    }

    @Test("A character outside the BMP counts as two UTF-16 units, as in JavaScript")
    func astralCharacter() throws {
        #expect(try inline("😀 银行 bank") == "😀 银行 (yínháng) bank")
        #expect(try inline("😀 银行 (yínháng) bank") == "😀 银行 (yínháng) bank")
    }

    @Test("The README example gives what the README says")
    func readmeExample() throws {
        #expect(try inline("- 零 zero\n- 一 one") == "- 零 (líng) zero\n- 一 (yī) one")
    }
}
