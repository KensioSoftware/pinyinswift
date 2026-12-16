// The port of pinyinjs's src/decode/split-infix.ts: how a 离合词 is read when
// more than a 个 stands between its halves (睡不着觉, 请了假, 睡了八个小时觉).
// ``separatedCompound`` asks this file for the tail's reading wherever the 个
// shape has nothing to say.

/// The tag prefix jieba gives a verb, so `vn` and `vd` are in.
private let verbTag = "v"

/// The numerals that count the time or the amount pushed into a 离合词:
/// ``quantityCharacters`` and 几, 幾 and 半.
///
/// pinyinjs builds a regex character class from these.
private let infixNumerals: Set<String> = quantityCharacters.union(["几", "幾", "半"])

/// What the verb half takes first: aspect, a potential complement, or a
/// result.
private let aspectMarks: Set<String> = ["了", "过", "過"]
private let potentialMarks: Set<String> = ["不", "得"]
private let potentialComplements: Set<String> = [
    "着", "著", "好", "了", "成", "够", "夠", "完", "饱", "飽", "上",
]
private let results: Set<String> = ["够", "夠", "好", "完", "饱", "飽", "足"]

/// The classifier, the 好 a sleep can be, and the units of the object's count.
private let infixClassifiers: Set<String> = ["个", "個"]
private let durations: [[String]] = ["小时", "小時", "钟头", "鐘頭", "天", "夜", "晚上", "会儿", "會兒"].map(
    toCharacters)
/// The verbal measures 次, 回, 遍 and 趟 count behind a numeral as well
/// (理过三次发).
private let infixCountedUnits: [[String]] = [
    "下", "次", "回", "遍", "趟", "年", "周", "週", "星期", "个月", "個月",
].map(toCharacters)
private let dian: Set<String> = ["点", "點"]
private let er: Set<String> = ["儿", "兒"]

/// The lengths the optional verb part of the pattern can take at the start of
/// an infix, in the order the regex tries them.
///
/// `(?:[了过過]|[不得][着著好了成够夠完饱飽上]|[够夠好完饱飽足]了?)?`
private func verbPartLengths(_ infix: [String]) -> [Int] {
    var lengths: [Int] = []
    let first = infix[js: 0] ?? ""
    let second = infix[js: 1] ?? ""
    if aspectMarks.contains(first) {
        lengths.append(1)
    }
    if potentialMarks.contains(first) && potentialComplements.contains(second) {
        lengths.append(2)
    }
    if results.contains(first) {
        if second == "了" {
            lengths.append(2)
        }
        lengths.append(1)
    }
    lengths.append(0)
    return lengths
}

/// How many of the characters from a position are infix numerals.
private func numeralRun(_ characters: [String], _ from: Int) -> Int {
    var at = from
    while infixNumerals.contains(characters[js: at] ?? "") {
        at += 1
    }
    return at - from
}

/// Whether the characters are exactly one of the words.
private func isOneOf(_ characters: [String], _ words: [[String]]) -> Bool {
    words.contains { $0 == characters }
}

/// Whether the rest of an infix matches the optional object part of the
/// pattern, through to the end.
///
/// `(?:N*[个個]好?|N*[个個]?(?:小时|…)|N+(?:下|年|…)|一?[点點][儿兒]?)?$`, where
/// `N` is one of ``infixNumerals``. None of the units starts with a numeral,
/// 个 or 好, so each alternative has one way to match.
private func matchesObjectPart(_ rest: [String]) -> Bool {
    if rest.isEmpty {
        return true
    }
    let numerals = numeralRun(rest, 0)
    let afterNumerals = rest.jsSlice(numerals)
    // N*[个個]好?
    if infixClassifiers.contains(afterNumerals[js: 0] ?? "") {
        let tail = afterNumerals.jsSlice(1)
        if tail.isEmpty || tail == ["好"] {
            return true
        }
    }
    // N*[个個]?(?:小时|小時|钟头|鐘頭|天|夜|晚上|会儿|會兒)
    if isOneOf(afterNumerals, durations) {
        return true
    }
    if infixClassifiers.contains(afterNumerals[js: 0] ?? "")
        && isOneOf(afterNumerals.jsSlice(1), durations)
    {
        return true
    }
    // N+(?:下|年|周|週|星期|个月|個月)
    if numerals > 0 && isOneOf(afterNumerals, infixCountedUnits) {
        return true
    }
    // 一?[点點][儿兒]?
    let point = rest[js: 0] == "一" ? rest.jsSlice(1) : rest
    if dian.contains(point[js: 0] ?? "") {
        let tail = point.jsSlice(1)
        if tail.isEmpty || (tail.count == 1 && er.contains(tail[0])) {
            return true
        }
    }
    return false
}

/// What can stand between a 离合词's halves besides a lone 个.
///
/// The verb half takes an aspect particle or a complement, and the object half
/// a count, in that order and either one alone (睡不着觉, 睡够了觉, 请了假,
/// 睡了十个小时觉, 放三天假, 睡一会儿觉, 睡了个好觉). 下 and 年 count only behind
/// a numeral, which keeps out the directional 下. 天 and 会儿 count bare.
///
/// pinyinjs tests the joined characters against a regex anchored at both ends
/// that requires at least one character. This matches the same strings,
/// character by character.
private func isInfix(_ infix: [String]) -> Bool {
    if infix.isEmpty {
        return false
    }
    return verbPartLengths(infix).contains { matchesObjectPart(infix.jsSlice($0)) }
}

/// How far back the head of a widely separated 离合词 is looked for.
///
/// 睡了十个小时觉 holds five characters between its halves.
private let widestInfix = 6

/// The tag prefix jieba gives a noun.
private let nounTag = "n"

/// Whether the tail at a position goes on into a noun it could be modifying.
///
/// 放了假钱 would not end the compound at 假: the 假 says what the money is. A
/// noun, or the 的 that marks an attributive, in the next place is the shape of
/// that reading, and the rule stands back from it.
private func modifiesWhatFollows(_ context: EdgeContext, _ at: Int) -> Bool {
    let next = context.characters[js: at + 1]
    return next == "的" || tagOf(context, next).jsHasPrefix(nounTag)
}

/// The directional complements the dictionary tags as verbs, and reads neutral
/// behind the verb they complete.
private let directions: Set<String> = ["来", "來", "去"]

/// Whether the tail at a position can be the object a verb is parted from.
///
/// The object of a 离合词 is a noun or a verb made into one (觉 is tagged `v`).
/// 来 and 去 are tagged verbs and are named, because a verb and the direction
/// it goes in are no verb and its object.
private func isObject(_ context: EdgeContext, _ at: Int) -> Bool {
    let tail = context.characters[js: at] ?? ""
    let tag = tagOf(context, tail)
    return !directions.contains(tail)
        && (tag.jsHasPrefix(nounTag) || tag.jsHasPrefix(verbTag))
}

/// The syllable a 离合词 separated by more than a 个 gives its tail, or `nil`.
///
/// The nearest head the infix pattern reaches is the one asked about. The pair
/// has to be tagged a verb itself, the tail has to be an object
/// (``isObject(_:_:)``), and must not run on into a noun
/// (``modifiesWhatFollows(_:_:)``). Only the tail is settled.
func widelySeparatedSyllableAt(_ context: EdgeContext, _ at: Int) -> Syllable? {
    let characters = context.characters
    var head = at - 2
    while head >= 0 && head >= at - 1 - widestInfix {
        defer { head -= 1 }
        if !isInfix(characters.jsSlice(head + 1, at)) {
            continue
        }
        let word = "\(characters[js: head] ?? "")\(characters[js: at] ?? "")"
        guard let entry = context.dictionary.lookup(word),
            entry.reading.count == 2,
            entry.partOfSpeech.jsHasPrefix(verbTag),
            isObject(context, at)
        else {
            continue
        }
        return modifiesWhatFollows(context, at) ? nil : entry.reading[1]
    }
    return nil
}

/// Whether the character at a position is the head of a 离合词 whose tail
/// stands further on.
///
/// 理过三次发 has 理发 parted around 过三次. jieba tags 理 a noun, so a rule
/// that asks for a verb in front of the 过 finds none, and the compound is the
/// evidence that 理 is one here.
func headsSeparatedCompound(_ context: EdgeContext, _ head: Int) -> Bool {
    let characters = context.characters
    if head < 0 {
        return false
    }
    var tail = head + 2
    while tail < characters.count && tail <= head + 1 + widestInfix {
        defer { tail += 1 }
        let word = "\(characters[js: head] ?? "")\(characters[js: tail] ?? "")"
        if let entry = context.dictionary.lookup(word),
            entry.reading.count == 2,
            entry.partOfSpeech.jsHasPrefix(verbTag),
            isInfix(characters.jsSlice(head + 1, tail)),
            isObject(context, tail)
        {
            return true
        }
    }
    return false
}
