// String operations that behave as their JavaScript counterparts do.
//
// pinyinjs indexes strings in UTF-16 code units, normalises with
// String.prototype.normalize, and compares code unit by code unit. Swift's
// String compares by canonical equivalence and counts grapheme clusters. The
// port goes through these helpers wherever the difference could change a
// result.

import Foundation

extension String {
    /// The NFD form, as `normalize("NFD")` gives it.
    var nfd: String {
        decomposedStringWithCanonicalMapping
    }

    /// The NFC form, as `normalize("NFC")` gives it.
    var nfc: String {
        precomposedStringWithCanonicalMapping
    }

    /// The string with JavaScript's `trim()` applied.
    ///
    /// JavaScript trims its WhiteSpace and LineTerminator characters, which
    /// include U+FEFF. Foundation's `.whitespacesAndNewlines` leaves U+FEFF
    /// and adds U+0085, so neither set is the other.
    var jsTrimmed: String {
        let scalars = unicodeScalars
        guard let start = scalars.firstIndex(where: { !$0.isJavaScriptWhitespace }) else {
            return ""
        }
        let end = scalars.lastIndex(where: { !$0.isJavaScriptWhitespace })!
        return String(scalars[start...end])
    }

    /// Whether the two strings hold the same UTF-16 code units, as
    /// JavaScript's `===` compares them.
    func isIdentical(to other: String) -> Bool {
        utf16.elementsEqual(other.utf16)
    }

    /// `startsWith` compared by code unit.
    func jsHasPrefix(_ prefix: String) -> Bool {
        utf16.starts(with: prefix.utf16)
    }

    /// `endsWith` compared by code unit.
    func jsHasSuffix(_ suffix: String) -> Bool {
        utf16.reversed().starts(with: suffix.utf16.reversed())
    }

    /// `replaceAll` with a literal pattern, matched by code unit.
    func jsReplacingAll(_ target: String, with replacement: String) -> String {
        replacingOccurrences(of: target, with: replacement, options: .literal)
    }

    /// `slice(start, end)` over UTF-16 code units.
    ///
    /// A cut through a surrogate pair leaves a lone surrogate in JavaScript.
    /// Swift cannot hold one in a `String`, so it becomes U+FFFD here.
    func utf16Slice(_ start: Int, _ end: Int? = nil) -> String {
        let units = Array(utf16)
        let from = Swift.min(Swift.max(start, 0), units.count)
        let to = Swift.min(Swift.max(end ?? units.count, from), units.count)
        return String(decoding: units[from..<to], as: UTF16.self)
    }
}

extension Unicode.Scalar {
    /// Whether JavaScript's `trim()` removes this scalar.
    var isJavaScriptWhitespace: Bool {
        switch value {
        case 0x09...0x0D, 0x20, 0xA0, 0x1680, 0x2000...0x200A, 0x2028, 0x2029, 0x202F,
            0x205F, 0x3000, 0xFEFF:
            true
        default:
            false
        }
    }

    /// Whether `.` in a JavaScript regular expression refuses this scalar.
    var isJavaScriptLineTerminator: Bool {
        switch value {
        case 0x0A, 0x0D, 0x2028, 0x2029:
            true
        default:
            false
        }
    }
}
