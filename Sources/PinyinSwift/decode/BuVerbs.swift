// The port of pinyinjs's src/decode/bu-verbs.ts.
//
// The verbs before a 不 that rule out a potential complement, and the words
// after one that do.

/// Verbs that take a clause, so that a 不 after them negates it: 我想不去,
/// 你要不来吗, 保持不动.
let takesClause: Set<String> = Set(
    toCharacters("想要会會能敢肯愿願该該可得说說是让讓叫请請")
        + [
            "愿意 願意 应该 應該 可以 能够 能夠 打算 决定 決定 希望 准备 準備",
            "答应 答應 同意 建议 建議 保证 保證 发誓 發誓 认为 認為 以为 以為",
            "觉得 覺得 知道 相信 听说 聽說 发现 發現 记得 記得 担心 擔心",
            "假装 假裝 表示 承认 承認 保持",
        ].flatMap { line in
            line.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
        }
)

/// What a verb before 不到 ends in where 不到 counts something short: 还有不到
/// 三个月.
let shortOf = "有"

/// The 到 of 不到.
let dao = "到"

/// What a count starts with, in both scripts.
private let countStarts: Set<String> = Set(
    toCharacters("一二三四五六七八九十两兩半几幾百千万萬零〇0123456789")
)

/// Whether a word starts with a count.
func startsCount(_ word: DecodedWord?) -> Bool {
    countStarts.contains(toCharacters(word?.text ?? "")[js: 0] ?? "")
}

/// Complements that stay complements after a verb taking a clause: 说不出来,
/// 想不起来.
let afterClause: Set<String> = [
    "出",
    "起",
    "出来",
    "出來",
    "起来",
    "起來",
]

/// Particles 分词连写 joins to the word before them, which a complement may
/// be: 走不动了 is written `zǒu bu dòngle`.
private let trailingParticles: Set<String> = Set(toCharacters("了啦呢吗嗎吧啊呀"))

/// Aspect on a verb, which says the 不 after it is not its complement:
/// 等了不到十分钟.
let buAspect: Set<String> = Set(toCharacters("了着著过過"))

/// A complement's text with any particle 分词连写 joined to it taken off.
func withoutParticles(_ text: String) -> String {
    var characters = toCharacters(text)
    while characters.count > 1 && trailingParticles.contains(characters.jsAt(-1) ?? "") {
        characters.removeLast()
    }
    return characters.joined()
}
