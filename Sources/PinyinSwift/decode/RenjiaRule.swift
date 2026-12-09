// The port of pinyinjs's src/decode/renjia-rule.ts.
//
// The dictionary holds 人家 as `rénjia`, the pronoun. A household is
// `rénjiā`, said after a count of households, a word for how many or how well
// off, or a description closed by 的: 这户人家, 很多人家, 有钱人家, 有的人家.

/// The 人 of 人家, the same in both scripts.
private let renjiaRen = "人"

/// The 家 of 人家, the same in both scripts.
private let renjiaJia = "家"

/// The reading of 家 in a household.
private let renjiaHousehold: Syllable = syllableOf("jiā")

/// The measure word households are counted by, in both scripts.
private let renjiaHu: Set<String> = ["户", "戶"]

/// What says how many households there are, or how well off one is, in both
/// scripts, read backwards from the 人. 好 is left out, since
/// 他酒量好人家送他 has the pronoun after it.
private let renjiaDescribing = [
    "有钱",
    "有錢",
    "富贵",
    "富貴",
    "贫苦",
    "貧苦",
    "贫寒",
    "貧寒",
    "穷苦",
    "窮苦",
    "普通",
    "平常",
    "寻常",
    "尋常",
    "殷实",
    "殷實",
    "很多",
    "许多",
    "許多",
    "不少",
    "好些",
    "家家",
    "穷",
    "窮",
    "富",
    "的",
]

/// Whether the text ending at a position spells one of the describing words.
private func spellsDescriptionBefore(_ characters: [String], _ at: Int) -> Bool {
    renjiaDescribing.contains { word in
        let length = toCharacters(word).count
        return characters.jsSlice(at - length, at).joined().isIdentical(to: word)
    }
}

/// Whether the 家 at a position closes a 人家 that is a household.
private func isHouseholdAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    if characters[js: at] != renjiaJia || characters[js: at - 1] != renjiaRen {
        return false
    }
    return renjiaHu.contains(characters[js: at - 2] ?? "")
        || spellsDescriptionBefore(characters, at - 1)
}

/// Whether an edge joins the 人 of a household 人家 to what stands before it:
/// 有钱人 and 穷人 are words, and the 人 belongs to the 家.
private func takesRenFrom(_ context: EdgeContext) -> Bool {
    let edge = context.edge
    let ren = edge.to - 1
    return edge.to - edge.from > 1
        && context.characters[js: ren] == renjiaRen
        && isHouseholdAt(context, edge.to)
}

/// 人家 read `rénjiā` where it is a household.
///
/// Where the frame holds, an edge reading the 家 as anything but `jiā` is
/// forbidden, and so is one joining its 人 to the words before. That leaves 人
/// and 家 to their own readings, with 家 forced to `jiā`.
let householdRenjia = EdgeRule(name: "household-renjia") { context in
    let edge = context.edge
    if edge.reading.count != edge.to - edge.from {
        return .keep
    }
    if takesRenFrom(context) {
        return .forbid
    }
    var verdict: EdgeVerdict = .keep
    var at = edge.from
    while at < edge.to {
        defer { at += 1 }
        if !isHouseholdAt(context, at) {
            continue
        }
        guard let here = edge.reading[js: at - edge.from] else {
            continue
        }
        if !isSameSyllable(here, renjiaHousehold) {
            return .forbid
        }
        if edge.to - edge.from == 1 {
            verdict = .force
        }
    }
    return verdict
}
