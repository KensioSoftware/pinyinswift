// The port of pinyinjs's src/script/glyphs.ts.

/// A regional 繁體 orthography: `TW` for 教育部標準字體 or `HK` for
/// 常用字字形表.
///
/// Only meaningful under ``Script/hant``. Taiwan and Hong Kong write the same
/// characters with the same readings, and disagree about the standard form of
/// 58 of them.
public enum Region: String, CaseIterable, Hashable, Sendable {
    case tw = "TW"
    case hk = "HK"
}

/// The 繁體 orthography written when the caller does not name one.
///
/// There is no region-free 繁體. Converting character by character from
/// OpenCC's baseline yields Hong Kong's forms, so a region is always applied
/// and always named. Taiwan's is the default.
public let defaultRegion = Region.tw

/// Read a table written as a flat run of `from`/`to` character pairs.
private func readPairs(_ pairs: String) -> [Unicode.Scalar: Unicode.Scalar] {
    let scalars = Array(pairs.unicodeScalars)
    var table: [Unicode.Scalar: Unicode.Scalar] = [:]
    var at = 0
    while at + 1 < scalars.count {
        table[scalars[at]] = scalars[at + 1]
        at += 2
    }
    return table
}

/// Variant 繁體 forms, each followed by the canonical form the dictionary
/// keys use, which is Taiwan's.
///
/// Nineteen mappings OpenCC makes are left out, because the variant is current
/// in the corpus the dictionary is built from: either a live 繁體 spelling (台,
/// 污, 濕) or a current 简体 character (着, 温, 脱).
private let canonicalPairs =
    "僞偽衹只啓啟喫吃粧妝嫺嫻嬀媯峯峰捝挩敍敘枴柺棁梲"
    + "樑梁枱檯涚涗潙溈潨潀爲為牀床癡痴皁皂竈灶糉粽糭粽"
    + "綫線緼縕繮韁纔才羣群脣唇蒀蒕蔘參蔿蒍藴蘊衆眾衞衛"
    + "裏裡覈核説說輼轀醖醞鉢缽鈎鉤鋭銳鍼針閲閱鮎鯰鰛鰮"
    + "麪麵齶顎"

/// Canonical 繁體 forms, each followed by the form Hong Kong writes: the 58
/// characters the two standards disagree about.
private let hongKongPairs =
    "兌兑叄叁啟啓囪囱媼媪嫻嫺峰峯么幺悅悦慍愠戶户挩捝"
    + "搵揾敓敚敘敍柺枴梲棁榲榅梁樑簷檐檯枱氳氲汙污洩泄"
    + "涗涚溫温溼濕熅煴床牀痺痹著着睪睾稅税縕緼韁繮群羣"
    + "脫脱膃腽臥卧臺台菸煙蒕蒀蔥葱蘊藴蛻蜕衛衞裡裏"
    + "說説轀輼醞醖鉤鈎銳鋭閱閲鯰鮎鰮鰛麵麪顎齶"

/// Variant 繁體 forms mapped to the canonical form, keyed by code point so
/// that no two glyphs are folded together by canonical equivalence.
let canonicalForms = readPairs(canonicalPairs)

/// Canonical 繁體 forms mapped to Hong Kong's.
let hongKongForms = readPairs(hongKongPairs)

/// Normalise one 繁體 character to the canonical form the dictionary stores.
///
/// Characters no table knows are returned unchanged.
public func toCanonicalGlyph(_ character: String) -> String {
    guard let scalar = singleScalar(character), let canonical = canonicalForms[scalar] else {
        return character
    }
    return String(canonical)
}

/// Normalise a whole 繁體 text to the canonical forms the dictionary stores.
///
/// Safe to run over 简体 or mixed text, because every variant that is also a
/// current 简体 character is left out of the table. Returns the text as it
/// is when nothing needs normalising.
public func toCanonicalGlyphs(_ text: String) -> String {
    guard text.unicodeScalars.contains(where: { canonicalForms[$0] != nil }) else {
        return text
    }
    var normalised = String.UnicodeScalarView()
    for scalar in text.unicodeScalars {
        normalised.append(canonicalForms[scalar] ?? scalar)
    }
    return String(normalised)
}

/// Write one canonical character in a region's orthography.
///
/// The syllable matters only for a character the two standards split on a
/// reading. See ``isReadingSensitive(_:)``.
public func toRegionalGlyph(
    _ character: String, _ region: Region, _ syllable: Syllable? = nil
) -> String {
    if region == defaultRegion {
        return character
    }
    if let split = splitFormAt(character, syllable) {
        return split
    }
    if let scalar = singleScalar(character), let regional = hongKongForms[scalar] {
        return String(regional)
    }
    return character
}

/// Every form a character can take in a region, likeliest first: the region's
/// own answer, then whatever a reading would have kept.
func regionalGlyphsOf(_ character: String, _ region: Region) -> [String] {
    uniqueExactly([toRegionalGlyph(character, region)] + splitFormsOf(character))
}

/// Write a whole canonical text in a region's orthography.
///
/// Readings line up with characters by position. A position with no syllable
/// takes the region's default form.
public func toRegionalGlyphs(
    _ text: String, _ region: Region, _ readings: [Syllable?] = []
) -> String {
    if region == defaultRegion {
        return text
    }
    var written = ""
    for (at, character) in toCharacters(text).enumerated() {
        written += toRegionalGlyph(character, region, readings[js: at] ?? nil)
    }
    return written
}
