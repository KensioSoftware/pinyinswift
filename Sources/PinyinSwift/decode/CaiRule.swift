// The port of pinyinjs's src/decode/cai-rule.ts.
//
// The 才能 that is 才 *only then* and 能 *can*, and not the noun *talent*.
// 怎样才能提高爆发力 and 必须先完成这件事才能回家 hold the adverb and the modal, and the
// decode read every one of them as the noun.

/// The word, in both scripts.
private let talent: Set<String> = ["才能"]

/// The characters that close a word in front of the noun: 的 (他的才能) and 有
/// (有才能). 才 and 能 can follow neither.
private let beforeNoun: Set<String> = ["的", "有"]

/// What can follow the noun and not the modal.
///
/// 能 needs a verb after it, so a 的 or the end of the run leaves it nothing to
/// be the modal of. A 是 or a degree word says something about the talent.
///
/// Named `caiAfterNoun` because hua-words exports `AFTER_NOUN`.
private let caiAfterNoun: Set<String> = ["的", "是", "很", "非常", "十分"]

/// The last UTF-16 code unit of a word, as `word.at(-1)` reads it, or `nil`
/// for the empty string. A lone surrogate becomes U+FFFD.
private func lastCodeUnit(_ word: String) -> String? {
    let length = word.utf16.count
    return length == 0 ? nil : word.utf16Slice(length - 1)
}

/// Whether a longer word ends at the 才, and would take it once 才能 is gone.
///
/// 处方才能买 is 处方 and then 才能, and taking the edge away let 方才 take the
/// 才. Which word the 才 belongs to is a question this rule cannot answer, so
/// it leaves the decode as it was. Only a tagged word counts.
private func isClaimed(_ context: EdgeContext, _ from: Int) -> Bool {
    wordsEndingAt(context, from + 1).contains { word in
        word.utf16.count > 1 && tagOf(context, word) != ""
    }
}

/// Whether the context at a 才能 says it is the noun.
private func isNoun(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    if wordsEndingAt(context, from).contains(where: { word in
        beforeNoun.contains(lastCodeUnit(word) ?? "")
    }) {
        return true
    }
    // Every word starting there is asked, since the longest hides the one the
    // rule is looking for: 音乐才能是否可以培养 has 是否 wrapped around its 是.
    let next = wordsStartingAt(context, to)
    return next.count == 0 || next.contains { caiAfterNoun.contains($0) }
}

/// 才能 is taken apart where a verb is left for 能 to be the modal of.
///
/// The noun is kept after a 的 or a 有, and before a 的, a 是, a degree word or
/// the end of the run. Everywhere else the 才 is the adverb and the 能 the
/// modal. The readings are `cái néng` either way, so this changes the
/// segmentation and the spacing.
let modalCai = EdgeRule(
    name: "modal-cai",
    verdictFor: { context in
        let edge = context.edge
        return talent.contains(edge.text)
            && !isClaimed(context, edge.from)
            && !isNoun(context, edge.from, edge.to)
            ? .forbid
            : .keep
    }
)
