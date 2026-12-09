// The port of pinyinjs's src/decode/complement-rule.ts.
//
// The rules for a 得 marking a complement, where a dictionary word would read
// it `dé`.

/// Whether a tag is one a word carries when the 得 after it marks a
/// complement: a verb or an adjective. `/^(?:v|a)/u` in pinyinjs.
///
/// Nouns are left out: they also stand before a modal 得 (多音字得看句子).
private func isComplementedTag(_ tag: String) -> Bool {
    tag.jsHasPrefix("v") || tag.jsHasPrefix("a")
}

/// A word beginning with 得 does not start where a complement 得 does.
///
/// The particle 得 attaches to the verb or adjective in front of it, so a key
/// spanning that 得 and the next character describes some other sentence:
/// 他冻得直发抖 came out `dòng dé zhí` on the strength of 得直. Only a key no
/// source has tagged is forbidden, since 得到, 得出 and 得体 are counted words.
let complementDe = EdgeRule(
    name: "complement-de",
    verdictFor: { context in
        let edge = context.edge
        if edge.to - edge.from < 2
            || edge.partOfSpeech != ""
            || !edge.text.jsHasPrefix("得")
        {
            return .keep
        }
        let before = wordEndingAt(context, edge.from)
        return isComplementedTag(tagOf(context, before)) ? .forbid : .keep
    }
)

/// 算得, which is the same in both scripts.
private let suanDe = "算得"

/// Whether a tag is what a complement of degree starts with: an adverb, a
/// degree word, an adjective, or the 跟 or 比 of a comparison.
/// `/^(?:d|zg|a|p)/u` in pinyinjs.
private func isDegreeTag(_ tag: String) -> Bool {
    tag.jsHasPrefix("d") || tag.jsHasPrefix("zg") || tag.jsHasPrefix("a") || tag.jsHasPrefix("p")
}

/// 算得 taken apart where it is 算 with a complement after it.
///
/// jieba tagged 算得 a verb read `suàn dé`, *to count as* (这算得什么), so
/// 祖冲之把圆周率算得非常准确 came out `suàn dé fēicháng`. With the word gone
/// the 得 reads as the particle. de-rule's `POTENTIAL_DE` handles 算得上.
let calculatingSuan = EdgeRule(
    name: "calculating-suan",
    verdictFor: { context in
        let edge = context.edge
        if edge.text != suanDe {
            return .keep
        }
        let after = wordStartingAt(context, edge.to)
        return isDegreeTag(tagOf(context, after)) ? .forbid : .keep
    }
)
