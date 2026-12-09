// A string key compared the way JavaScript compares strings.

/// A string that hashes and compares by Unicode scalar.
///
/// Swift's `String` treats canonically equivalent strings as equal. Every CJK
/// compatibility ideograph is canonically equivalent to a unified one (U+F9D1
/// to 六, for example), so a `String`-keyed table would answer for a
/// character that a JavaScript `Map` does not hold. Tables ported from
/// pinyinjs `Map`s and `Set`s key on this instead.
struct ExactString: Hashable, Sendable {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    static func == (left: ExactString, right: ExactString) -> Bool {
        left.text.unicodeScalars.elementsEqual(right.text.unicodeScalars)
    }

    func hash(into hasher: inout Hasher) {
        for scalar in text.unicodeScalars {
            hasher.combine(scalar)
        }
        hasher.combine(0xFFFF_FFFF as UInt32)
    }
}

/// Strings with their duplicates removed, first occurrence kept, as
/// `[...new Set(strings)]` gives them.
func uniqueExactly(_ strings: [String]) -> [String] {
    var seen = Set<ExactString>()
    return strings.filter { seen.insert(ExactString($0)).inserted }
}
