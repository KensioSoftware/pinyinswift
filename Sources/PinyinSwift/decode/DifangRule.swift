// The port of pinyinjs's src/decode/difang-rule.ts.
//
// Whether a 地方 is a place or the regions, and a 地道 the real thing or a
// tunnel. The dictionary holds 地方 as `dìfang` and 地道 as `dìdao`, and the
// frames below take the word apart where the full-tone sense is meant. All of
// this is 普通话: a `zh-TW` decode leaves the frames out.

/// The word 地方, the same in both scripts.
let difang = "地方"

/// The word 地道, the same in both scripts.
let didao = "地道"

/// The reading of 地 as the ground, which both full-tone senses keep.
private let di: Syllable = syllableOf("dì")

/// Words after 地方 that make it the regions, as against the centre: 地方政府,
/// 地方财政, 地方媒体, 地方口音. Each is matched as a word of its own.
private let administration = Set(
    [
        "政府 官员 官員 官吏 长官 長官 干部 幹部 领导 領導",
        "当局 當局 机关 機關 机构 機構 部门 部門 人大",
        "政权 政權 行政 政治 统治 統治 自治 势力 勢力",
        "法规 法規 制度 选举 選舉 议会 議會 治安",
        "财政 財政 经济 經濟 税收 稅收 债务 債務 银行 銀行",
        "保护主义 保護主義",
        "媒体 媒體 报纸 報紙 新闻 新聞 电视台 電視台",
        "教会 教會 召会 召會 文化 剧种 劇種 戏曲 戲曲",
        "名产 名產 特产 特產 口音 方言",
    ].flatMap { line in
        line.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
    }
)

/// What the regions are set against: the centre (中央和地方) and the army
/// (部队和地方, where 地方 is civilian life).
private let counterparts: Set<String> = ["中央", "部队", "部隊", "军队", "軍隊"]

/// What joins a counterpart to 地方 on either side of it.
private let joining = Set(toCharacters("和与與及到同跟"))

/// Words before 地方 that make it a region: 民族自治地方, 天圆地方.
private let regionBefore: Set<String> = ["自治", "天圆", "天圓"]

/// Whether the 地方 between two positions is set against a counterpart, on
/// either side of a joining word, or follows a word that makes it a region.
private func isAgainstCounterpart(_ characters: [String], _ from: Int, _ to: Int) -> Bool {
    let before = characters.jsSlice(max(0, from - 3), from)
    let after = characters.jsSlice(to, to + 3)
    let twoBefore = before.jsSlice(-2).joined()
    return regionBefore.contains(twoBefore)
        || (before.count == 3
            && counterparts.contains(before.jsSlice(0, 2).joined())
            && joining.contains(before[js: 2] ?? ""))
        || (joining.contains(after[js: 0] ?? "")
            && counterparts.contains(after.jsSlice(1).joined()))
}

/// Whether the 地方 between two positions is the regions.
private func isRegionalAt(_ context: EdgeContext, _ from: Int, _ to: Int) -> Bool {
    wordsStartingAt(context, to).contains { word in administration.contains(word) }
        || isAgainstCounterpart(context.characters, from, to)
}

/// The verdict on an edge where a word is to be taken apart and its 地 read
/// `dì`.
///
/// The word's own edge is forbidden, and so is a lone 地 read any other way:
/// left to itself the decode reads a 地 standing alone as the particle `de`.
private func takeApart(
    _ context: EdgeContext,
    _ word: String,
    _ holds: (EdgeContext, Int, Int) -> Bool
) -> EdgeVerdict {
    let characters = context.characters
    let edge = context.edge
    let to = edge.from + toCharacters(word).count
    if characters.jsSlice(edge.from, to).joined() != word {
        return .keep
    }
    // A longer word through the same characters is forbidden too, since in
    // these frames it can only cut into the word after: 地方官 out of 地方官员.
    if edge.to >= to {
        return holds(context, edge.from, to) ? .forbid : .keep
    }
    if edge.to - edge.from != 1 || !holds(context, edge.from, to) {
        return .keep
    }
    if let syllable = edge.reading.first, isSameSyllable(syllable, di) {
        return .force
    }
    return .forbid
}

/// 地方 taken apart where it is the regions.
///
/// 地方政府 came out `dìfang zhèngfǔ`, the government of a spot. Taking the
/// edge away leaves 地 and 方 their own readings, `dì fāng`.
let regionalDifang = EdgeRule(
    name: "regional-difang",
    verdictFor: { context in
        takeApart(context, difang, isRegionalAt)
    }
)

/// 地道 taken apart where it is a tunnel.
///
/// 挖地道 came out `wā dìdao`, digging the real thing. Taking the edge away
/// leaves 地 and 道 their own readings, `dì dào`.
let tunnelDidao = EdgeRule(
    name: "tunnel-didao",
    verdictFor: { context in
        takeApart(context, didao, isTunnelAt)
    }
)
