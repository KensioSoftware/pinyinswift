// The port of pinyinjs's src/search/reverse-index-format.ts.

/// How many positions one ``ReverseIndexBuild/step(positions:)`` covers by
/// default: on the order of a frame's work.
public let reverseIndexStep = 20_000

/// Fold a stored reading into the key a typist's spelling reaches it by.
///
/// `yin2 hang2` becomes `yinhang` and `lü4 se4` becomes `luse`: the spaces, the
/// tone digits and the umlaut go. The 儿化 r stays, so 玩儿 is keyed `wanr`.
///
/// The reading is expected in the notation the dictionary stores: lowercase,
/// tones as digits, syllables separated by spaces. Anything else passes
/// through, so `rèn shí` keys `rènshí`, which no query reaches. Use
/// ``foldReading(_:)`` for a reading written the way a person writes one.
public func readingKey(_ reading: String) -> String {
    var key = String.UnicodeScalarView()
    for scalar in reading.unicodeScalars {
        if scalar == " " || ("0"..."5").contains(scalar) {
            continue
        }
        key.append(scalar == "ü" ? "u" : scalar)
    }
    return String(key)
}
