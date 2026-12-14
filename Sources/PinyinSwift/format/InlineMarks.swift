// The port of pinyinjs's src/format/inline-marks.ts.

// The characters `convertInline` sorts a text by: Han, the punctuation Chinese
// is written with, and the pairs of marks that open and close a quotation.

/// Whether a character is Han, as `/\p{Script=Han}/u` tests one.
func isInlineHan(_ character: String) -> Bool {
    character.unicodeScalars.contains(where: isHanScalar)
}

/// Whether a character is punctuation that belongs to Chinese text: the CJK
/// symbols block, the fullwidth punctuation and digits, the vertical forms,
/// curly quotes, the ellipsis, the dash and the middle dot. The ideographic
/// space is left out, because a space ends a stretch whichever width it is.
/// So are the fullwidth Latin letters, which end a stretch as ASCII letters do.
func isChineseMark(_ character: String) -> Bool {
    character.unicodeScalars.contains { scalar in
        switch scalar.value {
        case 0x3001...0x303F, 0xFE30...0xFE4F, 0xFF01...0xFF20, 0xFF3B...0xFF40,
            0xFF5B...0xFF60, 0x2018...0x201F, 0x2026, 0x2014, 0x00B7, 0x30FB:
            true
        default:
            false
        }
    }
}

/// Whether a character is ASCII a stretch can carry inside it: digits, and
/// the decimal point and percent sign that a number reads with. Latin letters
/// are left out on purpose. A conversion passes them through without the
/// spaces around them, so 我用iPhone打电话 would come back as
/// `wǒ yòngiPhonedǎdiànhuà`.
func isNumberPart(_ character: String) -> Bool {
    character.unicodeScalars.contains { "0123456789.%".unicodeScalars.contains($0) }
}

/// Whether a character is an ASCII digit.
func isInlineDigit(_ character: String) -> Bool {
    character.unicodeScalars.contains { ("0"..."9").contains($0) }
}

/// Each opening mark and the mark that closes it.
let inlinePairs = OrderedMap<String, String>([
    ("“", "”"),
    ("‘", "’"),
    ("「", "」"),
    ("『", "』"),
    ("（", "）"),
    ("《", "》"),
    ("〈", "〉"),
    ("【", "】"),
    ("〔", "〕"),
    ("［", "］"),
    ("｛", "｝"),
])

/// The closing marks of ``inlinePairs``.
let inlineClosers = Set(inlinePairs.orderedValues)

/// Whether a character is a mark that ends a sentence, after which a long
/// stretch gets its own reading.
func isSentenceEnd(_ character: String) -> Bool {
    character.unicodeScalars.contains { "。．！？".unicodeScalars.contains($0) }
}
