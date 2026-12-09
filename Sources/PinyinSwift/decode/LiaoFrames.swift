// The port of pinyinjs's src/decode/liao-frames.ts: whether a 了 closes a
// potential complement, as in 吃得了.

/// The verbs that put a 得 in front of a 了 without making a complement.
///
/// Modal and phase verbs take another verb as their object. 他可能得了腮腺炎
/// is "he may have caught mumps", and both 得了 are `dé le`.
private let verbsOfVerbs: Set<String> = [
    "能",
    "可能",
    "会",
    "會",
    "可以",
    "应该",
    "應該",
    "该",
    "該",
    "要",
    "想",
    "愿意",
    "願意",
    "敢",
    "肯",
    "开始",
    "開始",
]

/// The tag jieba gives a noun made from a verb, such as 考试 and 比赛.
private let verbalNoun = "vn"

/// Verbs that jieba tags `zg`, a bound morpheme.
///
/// The tag is too broad to use on its own, since 您, 很 and 仍 carry it too.
/// These are the common verbs among the characters it is given.
private let morphemeVerbs = Set(
    toCharacters("穿掉选選丢丟挡擋护護寻尋搜刷抛拋抖吊削揭押判升")
)

/// Whether a word can take a potential complement.
///
/// A single character tagged as a verb of any kind is one, and so is one of
/// `morphemeVerbs`. A longer word has to be a verb rather than a noun made
/// from one, since 他考试得了一百分 is "he got a hundred in the exam".
private func takesComplement(_ context: EdgeContext, _ word: String) -> Bool {
    if verbsOfVerbs.contains(word) {
        return false
    }
    let tag = tagOf(context, word)
    if toCharacters(word).count == 1 {
        return tag.hasPrefix("v") || morphemeVerbs.contains(word)
    }
    return tag.hasPrefix("v") && tag != verbalNoun
}

/// The verb-and-得 words whose 得 can still mark a potential complement.
///
/// Every other verb that makes a word with 得 is a verb of its own, and the 了
/// after it is aspect: 获得了, 记得了. 来得了 is the potential of 来, and
/// 这算得了什么 the potential of 算.
private let potentialStems: Set<String> = ["来得", "來得", "算得"]

/// The verbs that make a word with 得 whose 了 is aspect.
///
/// The core tier holds single characters only and cannot tell 获得了 from
/// 吃得了. Most of these take 得 in its sense of obtaining; the rest are verbs
/// of knowing, the verbs 使得, 值得, 显得, 变得, 免得, 舍得 and 懒得, and 有得.
let lexicalStems: Set<String> = Set(
    toCharacters("获獲取赢贏夺奪谋謀求博购購征挣掙争爭赚賺")
        + toCharacters("记記觉覺懂晓曉认認")
        + toCharacters("使值显顯变變免舍捨懒懶有")
)

/// Whether the 了 at a position closes a potential complement.
///
/// 吃得了 is "able to eat it all" and reads `chī de liǎo`. The verb in front
/// of the 得 has to be a word of its own, so a verb that makes a word with the
/// 得 keeps the aspect 了 unless it is listed in `potentialStems`. 得了吧 and
/// 他得了病 have no verb in front of the 得, and in 确诊得了肺炎 the illness
/// after the 了 makes the 得 "to contract".
func isPotentialAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    if characters[js: at] != "了"
        || characters[js: at - 1] != "得"
        || obtainsAt(context, at - 1)
    {
        return false
    }
    let lexical = wordsEndingAt(context, at).contains { word in
        toCharacters(word).count > 1 && !potentialStems.contains(word)
    }
    if lexical || lexicalStems.contains(characters[js: at - 2] ?? "") {
        return false
    }
    guard let verb = wordEndingAt(context, at - 1) else {
        return false
    }
    return takesComplement(context, verb)
}
