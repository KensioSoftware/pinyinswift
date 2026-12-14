// The port of pinyinjs's src/numerals/number-cutter.ts: a counted number being
// cut into words, one character at a time.

private let zeros: Set<String> = ["零", "〇"]
private let ten = "十"
private let smallPlaces: Set<String> = ["百", "千"]
private let largePlaces: Set<String> = ["万", "萬", "亿", "億"]

/// The digits a counted number is written with: one to nine, 两 for two and 几
/// asking for one.
private let cutterDigits: Set<String> = Set(orderedDigits + ["两", "兩", "几", "幾"])

/// A counted number being cut, one character at a time.
struct NumberCutter {
    /// What the word being built holds so far.
    ///
    /// `digit` is one digit, `ten` ends in 十 and can take a digit, `full` ends
    /// in that digit, and `place` ends in 百, 千, 万 or 亿.
    private enum Open {
        case none, digit, ten, full, place
    }

    private(set) var parts: [NumberPart] = []
    private var word: [String] = []
    private var open: Open = .none
    private var isHyphenated = false

    private mutating func close() {
        if !word.isEmpty {
            parts.append(NumberPart(length: word.count, isHyphenated: isHyphenated))
        }
        word = []
        open = .none
        isHyphenated = false
    }

    private mutating func start(_ character: String, _ open: Open, _ isHyphenated: Bool = false) {
        close()
        word = [character]
        self.open = open
        self.isHyphenated = isHyphenated
    }

    private mutating func extend(_ character: String, _ open: Open) {
        word.append(character)
        self.open = open
    }

    /// Take a digit, or refuse it where two digits in a row are no rough
    /// number.
    private mutating func digit(_ character: String) -> Bool {
        if open == .ten {
            extend(character, .full)
            return true
        }
        if open == .digit || open == .full {
            if !isRoughPair(word.jsAt(-1) ?? "", character) {
                return false
            }
            start(character, .digit, true)
            return true
        }
        start(character, .digit)
        return true
    }

    private mutating func takeTen() -> Bool {
        if open == .digit {
            extend(ten, .ten)
            return true
        }
        if open == .ten || open == .full {
            return false
        }
        start(ten, .ten)
        return true
    }

    private mutating func largePlace(_ character: String) {
        let isAfterTen = open == .ten && word.count == 1
        if open == .digit || isAfterTen {
            extend(character, .place)
            return
        }
        start(character, .place)
    }

    /// Take the next character, or return false where the characters are not
    /// a counted number.
    mutating func take(_ character: String) -> Bool {
        if zeros.contains(character) {
            start(character, .none)
            close()
            return true
        }
        if cutterDigits.contains(character) {
            return digit(character)
        }
        if character == ten {
            return takeTen()
        }
        if smallPlaces.contains(character) {
            if open == .digit {
                extend(character, .place)
            } else {
                start(character, .place)
            }
            return true
        }
        if largePlaces.contains(character) {
            largePlace(character)
            return true
        }
        return false
    }

    mutating func finish() -> [NumberPart] {
        close()
        return parts
    }
}
