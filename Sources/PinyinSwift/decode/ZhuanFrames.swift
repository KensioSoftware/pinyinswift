// The port of pinyinjs's src/decode/zhuan-frames.ts.
//
// `zhuàn` turns round and round, and `zhuǎn` changes direction, state, post
// or vehicle. Both are verbs, so what tells them apart is the motion around
// them.

import Foundation

/// What going round something is said with, in both scripts: 绕着地球转,
/// 围着你转, 围绕太阳转.
private let zhuanAround = ["绕", "繞", "围着", "圍著", "围绕", "圍繞"]

/// What can close a clause after a 转 that is going round. 个 is out, since
/// 转个身 is turning round once.
private let zhuanClosing: Set<String> = ["的", "了", "着", "呀", "啊", "吧", "呢"]

/// What only turning round is followed by: 转起来, 转得, 转个不停. 转过身
/// reads `zhuǎn`, so 过 is out.
private let zhuanSpinning = ["起来", "得", "个不停"]

/// The laps a 转 goes round: 转一圈, 转了几圈, 转个圈.
private let zhuanLap = "圈"

/// Whether the text after a position is a number of laps, as in 一圈, 了三圈
/// and 个圈.
private func isLapAt(_ context: EdgeContext, _ at: Int) -> Bool {
    let characters = context.characters
    var from = at
    if characters[js: from] == "了" || characters[js: from] == "个" {
        from += 1
    }
    while quantityCharacters.contains(characters[js: from] ?? "") {
        from += 1
    }
    return characters[js: from] == zhuanLap
}

/// What says a 转 is still at it: 这条流水线每天都在转.
private let zhuanOngoing: Set<String> = ["在", "正在"]

/// Whether the clause before a position says the 转 goes round something.
private func isAroundBefore(_ context: EdgeContext, _ at: Int) -> Bool {
    let before = context.characters.jsSlice(0, at).joined()
    return zhuanAround.contains { before.range(of: $0, options: .literal) != nil }
}

/// Whether the 转 at a position is turning round: going round something, or
/// still at it.
private func isTurningAt(_ context: EdgeContext, _ at: Int) -> Bool {
    if startsWithAny(context, at + 1, zhuanSpinning) || isLapAt(context, at + 1) {
        return true
    }
    let closes = isRunEnd(context, at + 1) || isBareAt(context, at + 1, zhuanClosing)
    if !closes {
        return false
    }
    return isAroundBefore(context, at)
        || zhuanOngoing.contains(wordEndingAt(context, at) ?? "")
}

/// The characters before it that bind it into a compound reading it
/// otherwise: 运转, 旋转, 好转, 逆转, 周转. 公转 and 自转 read `zhuàn` and are
/// left out.
private let zhuanBoundBefore = charactersOf("运運旋扭流好逆周回反翻倒婉辗輾急掉")

/// The characters after it that bind it into such a compound.
private let zhuanBoundAfter: Set<String> = []

/// 转 read `zhuàn` where it is turning round.
let zhuanFrame = VerbalFrame(
    characters: ["转", "轉"],
    reading: syllableOf("zhuàn"),
    boundBefore: zhuanBoundBefore,
    boundAfter: zhuanBoundAfter,
    isVerbalAt: isTurningAt
)
