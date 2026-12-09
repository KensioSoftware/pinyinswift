// The port of pinyinjs's src/decode/de-rule.ts.
//
// The rules about 得 and 的, which are one character each and three jobs. 得 is
// stored as the structural particle with `dé` and `děi` as alternates, and 的
// as the particle. The taxi 的 has a file of its own.
//
// pinyinjs re-exports NOUN_HUA from here; in Swift ``nounHua`` is already
// visible across the module.

/// Whether a syllable is `děi`, the modal reading of 得.
private func isDei(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .d && syllable?.final == .ei && syllable?.tone == .third
}

/// What stands in front of a modal 得: a subject, an adverb, or a time word.
///
/// 我得走, 你就得去, 我今天得走. The particle 得 cannot follow any of these,
/// because it attaches to the predicate it modifies.
private let subjectTags: Set<String> = ["r", "d", "t"]

/// What follows a modal 得: the verb phrase it governs. Matched as tag
/// prefixes, as pinyinjs's `/^(?:v|p|d|a)/u` does.
///
/// Prepositions and adverbs are in because 我得在八月, 我得先走 and 我得快点 are
/// all modal.
private let governedTagPrefixes = ["v", "p", "d", "a"]

/// 得 read as `děi` where it is a modal rather than a particle.
///
/// 得 is stored `de` with `dé` and `děi` as alternates, so 我得走了 came out
/// `wǒ de zǒule`. The particle 得 always follows the verb or adjective it
/// attaches to, so a 得 with a pronoun, adverb or time word in front of it is
/// not that particle. Requiring a verb phrase after it as well keeps 得了感冒
/// (`dé`) out of it.
let modalDe = EdgeRule(name: "modal-de") { context in
    let edge = context.edge
    if edge.text != "得" || !isDei(edge.reading[js: 0]) {
        return .keep
    }
    let before = wordEndingAt(context, edge.from)
    let after = wordStartingAt(context, edge.to)
    let afterTag = tagOf(context, after)
    return subjectTags.contains(tagOf(context, before))
        && governedTagPrefixes.contains(where: { afterTag.jsHasPrefix($0) })
        ? .force
        : .keep
}

/// What a potential complement is made of, after the 得 that marks it:
/// 算得上, 买得起, 看得住.
///
/// 了 and 过 are absent because both are aspect markers as well as
/// complements, and the aspect is the commoner by a wide margin.
private let complements: Set<String> = ["上", "起", "下", "住"]

/// The tag prefix jieba gives a verb, which is what a complement attaches to.
private let verbTag = "v"

/// Whether a syllable is `dé`, the reading 得 takes as a verb of its own.
private func isDe(_ syllable: Syllable?) -> Bool {
    syllable?.initial == .d && syllable?.final == .e && syllable?.tone == .second
}

/// Whether a word starting at the complement takes it away from the 得.
///
/// 上级 is a word and nothing follows it that starts another, so the 上 of
/// 取得上级批准 belongs to it; 上道 is also a word, but 道歉 follows and is the
/// better claim on the 道, so the 上 is left to the 得.
private func isSwallowed(_ context: EdgeContext, _ at: Int) -> Bool {
    startsLongerWord(context, at) && !startsLongerWord(context, at + 1)
}

/// A verb and a 得 in front of a complement is not a word reading `dé`.
///
/// 他算得上一个作家 came out `suàn dé shàng`, because 算得 is a key read
/// `suàn dé`. In a potential complement the 得 is the particle. A verb before
/// the 得 rules out 只得上山, and the complement after it rules out
/// 取得上级批准.
let potentialDe = EdgeRule(name: "potential-de") { context in
    let characters = context.characters
    let edge = context.edge
    if edge.to - edge.from != 2
        || edge.text.utf16.last != "得".utf16.first
        || edge.reading.count != 2
        || !isDe(edge.reading[js: 1])
    {
        return .keep
    }
    if !tagOf(context, characters[js: edge.from]).jsHasPrefix(verbTag) {
        return .keep
    }
    return complements.contains(characters[js: edge.to] ?? "") && !isSwallowed(context, edge.to)
        ? .forbid
        : .keep
}

/// The tags a word carries when the 的 after it is the structural particle: a
/// pronoun, a noun, an adjective, a verb or a distinguishing word. Matched as
/// tag prefixes, as pinyinjs's `/^(?:r|n|a|v|b|z)/u` does.
private let modifiedTagPrefixes = ["r", "n", "a", "v", "b", "z"]

/// A word beginning with 的 does not start where the particle 的 does.
///
/// A dictionary key spanning the particle 的 and the head's first character is
/// describing some other sentence: 他的真名字 came out `tā dí zhēn míngzi` on
/// the strength of 的真. Only a key no source has tagged is forbidden, the line
/// ``teachingJiao`` draws; 的确, 的士 and 的哥 are tagged and left alone.
let particleDe = EdgeRule(name: "particle-de") { context in
    let edge = context.edge
    if edge.to - edge.from < 2 || edge.partOfSpeech != "" || !edge.text.jsHasPrefix("的") {
        return .keep
    }
    let before = wordEndingAt(context, edge.from)
    let beforeTag = tagOf(context, before)
    return modifiedTagPrefixes.contains(where: { beforeTag.jsHasPrefix($0) }) ? .forbid : .keep
}
