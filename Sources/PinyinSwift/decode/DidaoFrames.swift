// The port of pinyinjs's src/decode/didao-frames.ts.
//
// The frames that make a 地道 a tunnel rather than the real thing.
// DifangRule.swift takes 地道 apart where one of these holds.

/// Characters before 地道 that dig it, go into it or count it as a tunnel:
/// 挖地道, 钻进地道, 一条地道.
///
/// Only as a verb of their own or the end of one in `intoWords`, since
/// 引进地道的川菜 imports the real thing.
private let intoTunnel = Set(toCharacters("挖掘钻鑽进進入条條"))

/// Longer words before 地道 that end in one of `intoTunnel` and still go into
/// a tunnel or dig one.
private let intoWords = Set(
    [
        "钻进 鑽進 走进 走進 爬进 爬進 跑进 跑進 躲进 躲進 逃进 逃進",
        "进入 進入 挖掘 一条 一條",
    ].flatMap { line in
        line.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
    }
)

/// Characters after 地道 that place something in a tunnel or at its mouth:
/// 地道里, 地道口.
///
/// Only where they stand alone or open one of `inWords`, since 地道口味 and
/// 地道里脊 are the real thing.
private let inTunnel = Set(toCharacters("里裡裏口内內"))

/// Locatives after 地道 that place something in it: 躲在地道里面.
private let inWords = Set(
    ["里面 裡面 裏面 里头 裡頭 里边 裡邊 内部 內部"].flatMap { line in
        line.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
    }
)

/// Whether the 地道 between two positions is a tunnel.
func isTunnelAt(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    let characters = context.characters
    let before = wordEndingAt(context, from) ?? ""
    let after = wordsStartingAt(context, to)
    return
        (intoTunnel.contains(characters[js: from - 1] ?? "")
        && (toCharacters(before).count < 2 || intoWords.contains(before)))
        || (inTunnel.contains(characters[js: to] ?? "")
            && (!startsLongerWord(context, to)
                || after.contains { word in inWords.contains(word) }))
}
