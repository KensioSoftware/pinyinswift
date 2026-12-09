// The port of pinyinjs's src/orthography/parts.ts.

/// How a text pass rewrites a run of characters, one output string per input
/// character.
///
/// A pass may write a character as more than one, or as none, so long as it
/// writes exactly one string for each.
typealias RewriteCharacters = @Sendable ([String]) -> [String]

/// Apply a text pass across parts that must stay separate.
///
/// The pass runs over the characters of every part at once, and each part gets
/// its own characters back.
func rewriteParts(_ parts: [String], _ rewrite: RewriteCharacters) -> [String] {
    var owners: [Int] = []
    var characters: [String] = []
    for (at, part) in parts.enumerated() {
        for character in toCharacters(part) {
            characters.append(character)
            owners.append(at)
        }
    }

    let rewritten = rewrite(characters)
    var written = [String](repeating: "", count: parts.count)
    for (at, owner) in owners.enumerated() {
        written[owner] = (written[js: owner] ?? "") + (rewritten[js: at] ?? "")
    }

    return written
}
