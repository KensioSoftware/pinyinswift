// The port of pinyinjs's src/decode/dique-rule.ts.
//
// Whether a 的确 is the adverb or a 的 closing a verb before 确实. Written
// together as 的确实, either word can take the 确: 战争的确实在 is 的确 and 实在,
// and 你说的确实有道理 is 说的 and 确实.

/// The word, in both scripts.
private let dique: Set<String> = ["的确", "的確"]

/// The character that starts 确实 after the 确.
private let shi: Set<String> = ["实", "實"]

/// 的确 taken apart where a verb stands before it and 实 after it.
///
/// A 的 after a verb closes a 的 phrase, so the 确 belongs to 确实 and the 的
/// keeps its own reading, `de`. A noun or a pronoun before it keeps the adverb.
/// The verb is the longest word ending there, so the 争 of 战争 does not count
/// as one.
let verbalDeQueshi = EdgeRule(
    name: "verbal-de-queshi",
    verdictFor: { context in
        let edge = context.edge
        let characters = context.characters
        if !dique.contains(edge.text) || !shi.contains(characters[js: edge.to] ?? "") {
            return .keep
        }
        return tagOf(context, wordEndingAt(context, edge.from)).jsHasPrefix("v")
            ? .forbid
            : .keep
    }
)
