// The port of pinyinjs's src/numerals/characters.ts.

/// The digits zero to nine, in order.
let digitCharacters = "零一二三四五六七八九"

/// What each unit character multiplies by.
let unitValues: OrderedMap<String, Int> = OrderedMap([
    ("十", 10),
    ("百", 100),
    ("千", 1000),
    ("万", 10_000),
    ("亿", 100_000_000),
])

private let readings: [String: String] = [
    "零": "líng",
    "〇": "líng",
    "一": "yī",
    "二": "èr",
    "两": "liǎng",
    "兩": "liǎng",
    "三": "sān",
    "四": "sì",
    "五": "wǔ",
    "六": "liù",
    "七": "qī",
    "八": "bā",
    "九": "jiǔ",
    "十": "shí",
    "百": "bǎi",
    "千": "qiān",
    "万": "wàn",
    "萬": "wàn",
    "亿": "yì",
    "億": "yì",
    "点": "diǎn",
    "點": "diǎn",
    "负": "fù",
    "負": "fù",
    "分": "fēn",
    "之": "zhī",
    "百分之": "bǎi fēn zhī",
]

/// Every character that writes a quantity.
let quantityCharacters: Set<String> = Set(
    toCharacters(digitCharacters) + ["〇", "两", "兩"] + unitValues.keys + ["萬", "億"]
)

/// The reading of a numeral character, or `nil`.
func numeralSyllable(_ character: String) -> Syllable? {
    guard let spelling = readings[character] else {
        return nil
    }
    return readSyllable(spelling)
}

/// 一 read `yāo`, as it is in phone numbers.
func yaoSyllable() -> Syllable? {
    readSyllable("yāo")
}
