// The port of pinyinjs's src/decode/chang-span.ts.
//
// The 长 contexts that name a span of time or a change in length. In each, a
// word stands beside the 长 that only ever stands beside a length.

/// Spans a 长 in front of can only be measuring: 长时间, 长周末.
private let spans: Set<String> = ["时间", "時間", "时期", "時期", "周末", "週末", "假期"]

/// Whether a 长 stands in front of a span of time: 长时间, 长周末.
func isSpanAhead(_ context: EdgeContext) -> Bool {
    wordsStartingAt(context, context.edge.to).contains { word in
        spans.contains(word)
    }
}

/// The correlative that coordinates two qualities.
private let both = "又"

/// Whether a 长 is the first of two qualities a 又…又 joins: 又长又冷.
func isCoordinated(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    return characters[js: edge.from - 1] == both && characters[js: edge.to] == both
}

/// Verbs of becoming, which take a quality as their result.
private let becoming: Set<String> = ["变", "變", "变得", "變得"]

/// Whether a 长 is what something became: 白天日益变长, 影子变长了.
///
/// The clause has to end after it, since 变长出 would be a verb after all.
func isBecome(_ context: EdgeContext) -> Bool {
    wordsEndingAt(context, context.edge.from).contains { word in
        becoming.contains(word)
    } && closesClause(context)
}

/// The tag jieba gives a time word.
private let timeTag = "t"

/// Subjects that are spans themselves, which a 长 after can only measure. The
/// time words are taken by their tag and the rest named here.
private let spanSubjects: Set<String> = ["时间", "時間", "日子", "距离", "距離", "路程"]

/// Whether a 长 says how long a span is: 时间长了, 工作时间长.
///
/// The span is the word in front and the clause ends after the 长.
func isSpanMeasured(_ context: EdgeContext) -> Bool {
    wordsEndingAt(context, context.edge.from).contains { word in
        spanSubjects.contains(word) || tagOf(context, word) == timeTag
    } && closesClause(context)
}

/// The comparative marker, in both scripts.
private let than = "比"

/// The particle that makes what is before it a modifier.
private let modifying = "的"

/// Whether a 长 closes a comparison: 时间比我想的长, 其刀刃比大刀长.
///
/// A 比 standing as a word of its own earlier in the run sets up the
/// comparison. A 比 opening a longer word (比作, 比较) is something else, and a
/// 的 after the 长 makes it a modifier inside the clause.
func isComparedWith(_ context: EdgeContext) -> Bool {
    let characters = context.characters
    let edge = context.edge
    let compares =
        characters
        .jsSlice(0, edge.from)
        .enumerated()
        .contains { at, character in
            character == than && !startsLongerWord(context, at)
        }
    return compares && characters[js: edge.to] != modifying && closesClause(context)
}
