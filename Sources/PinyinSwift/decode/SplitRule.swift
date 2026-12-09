// The port of pinyinjs's src/decode/split-rule.ts: how a 离合词 is read once
// something has been pushed into the middle of it (请个假, 请了假, 请了三天假).

/// The classifier that separates the halves, in both scripts.
///
/// 个 alone. The dictionary tags 道, 名, 家, 子, 口 and 集 `q` too, and those
/// spend almost all of their time as ordinary morphemes, so widening to the
/// whole `q` tag buried the signal in noise (知道了 read its 了 off 知了). 下 and
/// 回 also head directional complements, and adding them cost 34 wrong firings
/// to gain none.
private let classifier: Set<String> = ["个", "個"]

/// The tag prefix jieba gives a verb, so that `vn` and `vd` are in. 有空 is
/// tagged `vn`.
private let verbTag = "v"

/// The pair a classifier separates at a position: the word and which half the
/// position is.
private struct Separated {
    let word: String
    let offset: Int
}

/// The two halves a classifier separates at a position, or `nil`.
///
/// A 个 in front of the position makes it the tail, and a 个 behind it makes it
/// the head. Both are wanted, because either half can be the polyphone: 请个假
/// misreads the 假 and 弹个琴 the 弹.
private func separatedAt(_ context: EdgeContext, _ at: Int) -> Separated? {
    let characters = context.characters
    if classifier.contains(characters[js: at + 1] ?? "") && at + 2 < characters.count {
        return Separated(
            word: "\(characters[js: at] ?? "")\(characters[js: at + 2] ?? "")",
            offset: 0
        )
    }
    if classifier.contains(characters[js: at - 1] ?? "") && at >= 2 {
        return Separated(
            word: "\(characters[js: at - 2] ?? "")\(characters[js: at] ?? "")",
            offset: 1
        )
    }
    return nil
}

/// Whether a tagged word of more than one character starts at a position.
///
/// The guard that keeps the rule off a 个 that is counting the word after it:
/// 我看见那儿有个奇怪的女人 has 有奇 behind it, and 奇 opens 奇怪. A tag is asked
/// for and not merely a key, because the tag is the record that somebody
/// counted the word.
private func splitOpensTaggedWord(_ context: EdgeContext, _ at: Int) -> Bool {
    wordsStartingAt(context, at).contains { word in
        toCharacters(word).count > 1 && tagOf(context, word) != ""
    }
}

/// The syllable a separated compound gives one of its halves, or `nil`.
///
/// The pair has to be a word the dictionary tags, the character in front has
/// to be a verb (which separates 请个假 from 一个只 and 两个都), and the far half
/// has to stand clear of a tagged word of its own. Without a 个 the wider infix
/// of ``widelySeparatedSyllableAt(_:_:)`` is asked instead.
private func separatedSyllableAt(_ context: EdgeContext, _ at: Int) -> Syllable? {
    guard let separated = separatedAt(context, at) else {
        return widelySeparatedSyllableAt(context, at)
    }
    let word = separated.word
    let offset = separated.offset
    guard let entry = context.dictionary.lookup(word),
        entry.reading.count == 2,
        entry.partOfSpeech != ""
    else {
        return nil
    }
    let head = toCharacters(word).first ?? ""
    if !tagOf(context, head).jsHasPrefix(verbTag) {
        return nil
    }
    let tail = offset == 1 ? at : at + 2
    return splitOpensTaggedWord(context, tail) ? nil : entry.reading[js: offset]
}

/// Whether a pair the dictionary holds carries the unseparated reading across.
///
/// Forcing the single-character edge settles nothing on its own, since a
/// reading spanning two characters brings its own half with it: 能给我打个折么
/// read `shémǒ` off the untagged key 折么. A tagged word is left alone.
private func carriesReading(_ context: EdgeContext, _ edge: LatticeEdge) -> Bool {
    if edge.partOfSpeech != "" || edge.reading.count != edge.to - edge.from {
        return false
    }
    return edge.reading.enumerated().contains { offset, syllable in
        guard let said = separatedSyllableAt(context, edge.from + offset) else {
            return false
        }
        return !isSameSyllable(syllable, said)
    }
}

/// A 离合词 keeps its reading when a 量词 is pushed into the middle of it.
///
/// 请假 is `qǐngjià`, and 请个假 came out `qǐng gè jiǎ` because the word the
/// reading hangs on is no longer there to be matched. A 离合词 is a verb and its
/// object written as one word, so the halves come apart and take an infix. See
/// ``separatedSyllableAt(_:_:)`` for the conditions, and
/// ``widelySeparatedSyllableAt(_:_:)`` for infixes longer than a 个. Both halves
/// are settled, because either can be the polyphone.
let separatedCompound = EdgeRule(
    name: "separated-compound",
    verdictFor: { context in
        let edge = context.edge
        if edge.to - edge.from != 1 || edge.reading.count != 1 {
            return carriesReading(context, edge) ? .forbid : .keep
        }
        let said = separatedSyllableAt(context, edge.from)
        let here = edge.reading[js: 0]
        guard let said, let here else {
            return .keep
        }
        return isSameSyllable(here, said) ? .force : .keep
    }
)
