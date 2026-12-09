// The port of pinyinjs's src/decode/verbal-rule.ts.

/// Every frame, one to a character.
let verbalFrames: [VerbalFrame] = [
    liangFrame,
    shuFrame,
    tiaoFrame,
    jiFrame,
    zhuanFrame,
    dingFrame,
    jieFrame,
    xiangFrame,
    chongFrame,
]

/// The frames by the characters they read.
private let framesByCharacter: [String: VerbalFrame] = {
    var frames: [String: VerbalFrame] = [:]
    for frame in verbalFrames {
        for character in frame.characters {
            frames[character] = frame
        }
    }
    return frames
}()

/// The frame saying the character at a position is its verb, or `nil`.
private func frameAt(_ context: EdgeContext, _ at: Int) -> VerbalFrame? {
    guard let frame = framesByCharacter[context.characters[js: at] ?? ""] else {
        return nil
    }
    if isBoundAt(context, at, frame)
        || isHeldAgainst(context, at, frame.reading)
        || !frame.isVerbalAt(context, at)
    {
        return nil
    }
    return frame
}

/// The verb's reading for nine characters where the sentence uses the verb:
/// 量, 数, 调, 系, 转, 钉, 结, 相 and 冲.
///
/// Each is stored with the reading it has inside words first, so a character
/// standing alone takes that reading even where it is the verb. Where a frame
/// holds, the edge of the character alone reading the verb is forced, and an
/// edge of several characters reading it some other way is forbidden. A
/// tagged word holding the character with another reading is left alone.
let verbalReading = EdgeRule(name: "verbal-reading") { context in
    let edge = context.edge
    if edge.reading.count != edge.to - edge.from {
        return .keep
    }
    var verdict: EdgeVerdict = .keep
    var at = edge.from
    while at < edge.to {
        defer { at += 1 }
        guard let frame = frameAt(context, at) else {
            continue
        }
        guard let here = edge.reading[js: at - edge.from] else {
            continue
        }
        if !isSameSyllable(here, frame.reading) {
            return edge.to - edge.from == 1 ? .keep : .forbid
        }
        if edge.to - edge.from == 1 {
            verdict = .force
        }
    }
    return verdict
}
