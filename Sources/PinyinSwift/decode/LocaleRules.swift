// The port of pinyinjs's src/decode/locale-rules.ts.

/// The rules for 國語, which reads 地方 and 地道 without the mainland's
/// neutral tones.
private let taiwanReadingRules: [EdgeRule] = readingRules.filter {
    $0.name != regionalDifang.name && $0.name != tunnelDidao.name
}

/// The reading rules a locale decodes with.
func readingRulesFor(_ locale: ChineseLocale) -> [EdgeRule] {
    locale == .zhTW ? taiwanReadingRules : readingRules
}

/// The 國語 reading of 地方 or 地道, which restores each neutral syllable's
/// own tone, or `nil` for any other word.
func taiwanReadingOf(_ dictionary: PinyinDictionary, _ word: DecodedWord) -> [Syllable]? {
    if word.text != difang && word.text != didao {
        return nil
    }
    let characters = toCharacters(word.text)
    return word.reading.enumerated().map { at, syllable in
        if syllable.tone != .neutral {
            return syllable
        }
        let own = dictionary.lookup(characters[js: at] ?? "")?.reading.first
        if let own, own.initial == syllable.initial, own.final == syllable.final {
            return own
        }
        return syllable
    }
}
