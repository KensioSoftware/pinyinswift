// The port of pinyinjs's src/orthography/complements.ts: a one-syllable verb
// and the one-syllable complement after it.
//
// GB/T 16159-2012 6.1.2.4 writes the two as one word where both are a single
// syllable (搞坏 `gǎohuài`, 走来 `zǒulái`, 化为 `huàwéi`) and apart otherwise
// (走进来 `zǒu jìnlái`, 整理好 `zhěnglǐ hǎo`). The dictionary holds the common
// pairs (打死, 看见, 听懂), and the rest decode as two words.

/// jieba's verb tag and the catch-all tag it gives many verbs (选, 穿).
private let verbTags: Set<String> = ["v", "zg"]

/// Verbs that take a whole clause or another verb after them.
///
/// 想走, 要完 and 爱住 are a verb and what it governs. The directional verbs
/// are here too, since 来到 and 进来 are dictionary words and anything else
/// after one of them starts a new phrase.
private let governingVerbs: Set<String> = Set(
    toCharacters(
        "是有没沒要会會能想可该該得肯敢愿願让讓叫请請使令像如无無爱愛怕教帮幫陪等试試算"
            + "来來去到上下进進出回过過起开開在给給被把将將"
    )
)

/// The results a verb is written solid with.
///
/// Each is rarely a verb or an object of its own straight after a
/// one-syllable verb. 好, 走, 对 and 会 are left out, since 说好不去 and 学会计
/// are as likely as 说好 and 学会.
private let results: Set<String> = Set(
    toCharacters("完坏壞掉懂错錯破碎断斷饱飽醉腻膩垮塌醒透满滿住死光成到")
)

/// The verbs of motion and carrying that 来 and 去 follow as a direction.
///
/// A list, because 来 and 去 are verbs of their own after anything else: 我想
/// 来 and 请去 are two words.
private let movingVerbs: Set<String> = Set(
    toCharacters(
        "走跑飞飛拿送带帶寄搬赶趕游爬跳冲衝传傳吹飘飄流滚滾追运運派买買借取端抬扔扑撲"
            + "迎驶駛奔逃闯闖拉推提抱背牵牽领領引换換招捎递遞射投涌湧袭襲刮划骑騎挤擠转轉钻鑽"
            + "溜踢抢搶捡撿弄搞"
    )
)

/// The verbs 为 follows as a complement, read `wéi`: 选为 *elect as*, 化为
/// *turn into*.
private let becomingVerbs: Set<String> = Set(
    toCharacters(
        "选選化评評定改升译譯封转轉誉譽贬貶列视視称稱变變分立判命尊拜推聘降并併合划劃折写寫读讀"
    )
)

private let directions: Set<String> = Set(toCharacters("来來去"))
private let becoming: Set<String> = Set(toCharacters("为為"))

/// Whether a word is a single character read as a single syllable.
private func isSingle(_ word: DecodedWord) -> Bool {
    toCharacters(word.text).count == 1
        && word.reading.count == 1
        && word.reading[0].erhua != true
        && !word.isProperNoun
}

/// Whether a complement is written solid with the verb before it.
private func isComplementOf(_ word: DecodedWord, _ verb: DecodedWord) -> Bool {
    if !isSingle(word) || !isSingle(verb) || word.separator != nil {
        return false
    }
    if becoming.contains(word.text) {
        return becomingVerbs.contains(verb.text)
    }
    if directions.contains(word.text) {
        return movingVerbs.contains(verb.text)
    }
    return results.contains(word.text)
        && verbTags.contains(verb.partOfSpeech)
        && !governingVerbs.contains(verb.text)
        && word.reading[js: 0]?.tone != .neutral
}

/// The complement as it is read: 为 after a verb is `wéi`. A reading the
/// caller asserted is kept.
private func asComplement(_ word: DecodedWord, _ isHinted: Bool) -> DecodedWord {
    guard becoming.contains(word.text), !isHinted else {
        return word
    }
    var complement = word
    complement.reading = word.reading.map { syllable in
        var rising = syllable
        rising.tone = .second
        return rising
    }
    return complement
}

/// 搞坏 is `gǎohuài`, 走来 `zǒulái` and 选为 `xuǎnwéi`.
///
/// Only two single syllables are joined, and only once: the verb has to stand
/// as a word of its own, so 吃完 takes no third syllable.
let verbComplements = GroupingRule(
    name: "verb-complements",
    apply: { words, _, context in
        let hinted = context?.hinted ?? []
        var grouped: [DecodedWord] = []
        var isJoined = false
        var offset = 0
        for word in words {
            let start = offset
            offset += characterCount(word.text)
            if let head = grouped.last, !isJoined, isComplementOf(word, head) {
                grouped[grouped.count - 1] = join(head, asComplement(word, hinted.contains(start)))
                isJoined = true
                continue
            }
            grouped.append(word)
            isJoined = false
        }
        return grouped
    }
)
