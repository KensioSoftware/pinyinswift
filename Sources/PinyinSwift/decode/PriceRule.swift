// The port of pinyinjs's src/decode/price-rule.ts.
//
// A price is a number and the unit it counts, and 只要 before one is *only
// costs*. jieba counts 一元, 五元, 五毛 and 三角 as words, so the decode split
// prices by which numbers jieba happened to see before the unit.

/// 元, which after a number is the yuan whatever surrounds it.
///
/// ``binary`` is the one number kept.
private let yuan: Set<String> = Set(toCharacters("元圆圓"))

/// 毛 and 角, the tenth of a yuan, which after a number is as often something
/// else (三角, 八角, 三毛). Each is cut only where ``isPriced(_:)`` finds money
/// around it.
private let jiao: Set<String> = Set(toCharacters("毛角"))

/// What says a 毛 or 角 counts money: the money after it, or the larger unit
/// before its number, as in 两块五毛.
private let moneyAfter: Set<String> = Set(toCharacters("钱錢"))
private let unitBefore: Set<String> = Set(toCharacters("块塊元圆圓"))

/// Every unit of money a number can count, whatever jieba tags it.
private let moneyUnits: Set<String> = Set(toCharacters("元圆圓块塊毛角"))

/// The verbs of paying and costing that put a 毛 or 角 after them.
private let costing: Set<String> = Set(toCharacters("要花卖賣值付收"))

/// The tenth of a yuan with 钱 after it, which jieba counts as one word and
/// CC-CEDICT does not hold. After a number it is the unit and the money.
private let jiaoMoney: Set<String> = ["毛钱", "毛錢", "角钱", "角錢"]

/// The 只要 that is *only costs* before a number.
private let onlyIf: Set<String> = ["只要"]

/// Whether every character of a stretch is part of a number.
private func isNumber(_ characters: [String]) -> Bool {
    characters.count > 0
        && characters.allSatisfy { quantityCharacters.contains($0) }
}

/// Whether a tagged word of more than one character starts at a position.
///
/// 三元色混合 has 元色 starting at its 元, and cutting 三元 would hand the 元 to
/// it. 毛钱 and 角钱 are not asked about, since ``isCountedMoney(_:)`` cuts them
/// too.
private func priceOpensTaggedWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsStartingAt(context, at).contains { word in
        toCharacters(word).count > 1
            && tagOf(context, word) != ""
            && !jiaoMoney.contains(word)
    }
}

/// Whether the 毛 or 角 closing a stretch counts money.
private func isPriced(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    if moneyAfter.contains(characters[js: edge.to] ?? "") {
        return true
    }
    let before = characters[js: edge.from - 1] ?? ""
    if unitBefore.contains(before) || costing.contains(before) {
        return true
    }
    return before == "了" && costing.contains(characters[js: edge.from - 2] ?? "")
}

/// 二 written alone before 元, which is *binary* and not two yuan.
///
/// A 二 at the end of a longer number is money again: 四十二元.
private let binary = "二"

/// Whether an edge is a number written up against the unit of a price.
private func isPrice(_ context: EdgeContext) -> Bool {
    let around = context.characters
    let edge = context.edge
    let characters = toCharacters(edge.text)
    let unit = characters.jsAt(-1) ?? ""
    let number = characters.jsSlice(0, -1)
    if characters.count < 2 || !isNumber(number) {
        return false
    }
    if number.joined() == binary
        && !quantityCharacters.contains(around[js: edge.from - 1] ?? "")
    {
        return false
    }
    if priceOpensTaggedWord(context, edge.to - 1) {
        return false
    }
    return yuan.contains(unit) || (jiao.contains(unit) && isPriced(context))
}

/// Whether an edge is 毛钱 or 角钱 straight after a number.
private func isCountedMoney(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    return jiaoMoney.contains(edge.text)
        && quantityCharacters.contains(characters[js: edge.from - 1] ?? "")
}

/// How far the number starting at a position runs.
private func numberEnd(_ characters: [String], _ from: Int) -> Int {
    var at = from
    while quantityCharacters.contains(characters[js: at] ?? "") {
        at += 1
    }
    return at
}

/// Whether a measure word or a unit follows the number at a position.
///
/// The 只要 of *so long as* can open a clause with 一 in it (只要一下雨就), and
/// the 一 there is no quantity. A number that counts something has the thing's
/// unit straight after it: 只要五元, 只要一碗, 只要两分钟.
private func priceIsCounted(_ context: EdgeContext, _ from: Int) -> Bool {
    let end = numberEnd(context.characters, from)
    if end == from {
        return false
    }
    return wordsStartingAt(context, end).contains { word in
        let tag = tagOf(context, word)
        return tag.jsHasPrefix("q")
            || tag.jsHasPrefix("m")
            || moneyUnits.contains(toCharacters(word)[js: 0] ?? "")
    }
}

/// Whether a 只要 stands before a number counting something.
private func isOnlyCosting(_ context: EdgeContext) -> Bool {
    let edge = context.edge
    return onlyIf.contains(edge.text) && priceIsCounted(context, edge.to)
}

/// A price is cut from its unit, and 只要 before one into 只 and 要.
///
/// Every number before 元 but a lone 二 is cut from it. A number before 毛 or
/// 角 is cut where money is around it, and 毛钱 and 角钱 after a number into the
/// unit and 钱. 只要 is cut where the number after it counts something. The
/// readings are the same either way, so this changes the segmentation and the
/// spacing.
let pricedUnit = EdgeRule(
    name: "priced-unit",
    verdictFor: { context in
        isPrice(context) || isCountedMoney(context) || isOnlyCosting(context)
            ? .forbid
            : .keep
    }
)
