// The part of pinyinjs's src/script/glyphs.ts that dictionary lookups need:
// folding regional 繁體 glyph forms to the ones the keys are written in.

/// Pairs of a glyph and the form the dictionary keys use, one after the other.
private let canonicalPairs =
    "僞偽衹只啓啟喫吃粧妝嫺嫻嬀媯峯峰捝挩敍敘枴柺棁梲"
    + "樑梁枱檯涚涗潙溈潨潀爲為牀床癡痴皁皂竈灶糉粽糭粽"
    + "綫線緼縕繮韁纔才羣群脣唇蒀蒕蔘參蔿蒍藴蘊衆眾衞衛"
    + "裏裡覈核説說輼轀醖醞鉢缽鈎鉤鋭銳鍼針閲閱鮎鯰鰛鰮"
    + "麪麵齶顎"

/// Each variant glyph's canonical form, keyed by code point so that no two
/// glyphs are folded together by canonical equivalence.
let canonicalForms: [Unicode.Scalar: Unicode.Scalar] = {
    let scalars = Array(canonicalPairs.unicodeScalars)
    var table: [Unicode.Scalar: Unicode.Scalar] = [:]
    var at = 0
    while at + 1 < scalars.count {
        table[scalars[at]] = scalars[at + 1]
        at += 2
    }
    return table
}()

/// The canonical form of one character.
func toCanonicalGlyph(_ character: String) -> String {
    guard character.unicodeScalars.count == 1,
        let canonical = canonicalForms[character.unicodeScalars.first!]
    else {
        return character
    }
    return String(canonical)
}

/// A text with every variant glyph replaced by its canonical form.
func toCanonicalGlyphs(_ text: String) -> String {
    guard text.unicodeScalars.contains(where: { canonicalForms[$0] != nil }) else {
        return text
    }
    var normalised = String.UnicodeScalarView()
    for scalar in text.unicodeScalars {
        normalised.append(canonicalForms[scalar] ?? scalar)
    }
    return String(normalised)
}
