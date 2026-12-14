// The port of pinyinjs's src/orthography/number-units.ts.

/// The units that stay apart even when the decode wrote them into a single
/// word with their number. 千年 on its own is a millennium and keeps its word.
let alwaysApart: Set<String> = ["号", "號", "日", "周", "週"]

/// Words ending in a unit that mean something else. 四周 is all around, as in
/// 看了看四周, far more often than it is four weeks.
let keptWhole: Set<String> = ["四周", "四週"]

/// Whether a cut writes a hyphen anywhere, which a rough number does.
func hasHyphen(_ parts: [NumberPart]) -> Bool {
    parts.contains(where: \.isHyphenated)
}

/// Whether a number the dictionary gave as one word keeps its unit: any unit
/// but the ones always written apart, and 四周 whatever its unit.
func isKeptWhole(_ text: String, _ unit: String?) -> Bool {
    guard let unit else {
        return true
    }
    return !alwaysApart.contains(unit) || keptWhole.contains(text)
}
