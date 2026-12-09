// The port of pinyinjs's src/decode/hua-speaking.ts.

// What a verb of speaking says about the 话 after a 的: 说的话, 说这样的话,
// 说句简单的话.

/// The character at a position, or the empty string beyond either end.
func at(_ context: EdgeContext, _ index: Int) -> String {
    context.characters[js: index] ?? ""
}

/// Whether the 的 is the object marker of a verb of speaking.
///
/// 说的话, 所说的话, 说过的话 and 说出来的话 all qualify, unless a manner stands
/// in front of the verb or somebody is asked for an opinion: 这么说的话 and
/// 要我说的话.
func followsSpeaking(_ context: EdgeContext, _ from: Int) -> Bool {
    var verb = from - 1
    while verb > from - 4 && speakingTail.contains(at(context, verb)) {
        verb -= 1
    }
    if !speaking.contains(at(context, verb)) {
        return false
    }
    if let word = wordEndingAt(context, verb + 1, 2), notSpeaking.contains(word) {
        return false
    }
    if asking.contains(at(context, verb - 2)) && at(context, verb - 1) == "我" {
        return false
    }
    let mannerWord = wordEndingAt(context, verb, 2)
    return mannerWord == nil || !manner.contains(mannerWord!)
}

/// Whether the 的 follows a kind of words a verb of speaking is saying:
/// 说这样的话, 说过那样的话 and 讲同样的话.
func saysKind(_ context: EdgeContext, _ from: Int) -> Bool {
    guard let kindWord = wordEndingAt(context, from, 2), kind.contains(kindWord) else {
        return false
    }
    var verb = from - toCharacters(kindWord).count - 1
    if speakingTail.contains(at(context, verb)) {
        verb -= 1
    }
    return speaking.contains(at(context, verb))
}

/// Whether a 句, or a 些 after a verb of speaking, counts the words.
///
/// 句 is the classifier of 话, so one in the few characters before the 的 is
/// counting the head: 一句感谢的话. 些 counts anything, so it counts the words
/// only when it is what is said: 说些傻乎乎的话, 说一些下流的话.
func isCounted(_ context: EdgeContext, _ from: Int) -> Bool {
    var index = from - 1
    while index >= max(0, from - 4) {
        defer { index -= 1 }
        let character = at(context, index)
        if character == "的" {
            return false
        }
        if character == "句" {
            return true
        }
        if character == "些" {
            let verb = at(context, index - 1) == "一" ? index - 2 : index - 1
            return speaking.contains(at(context, verb))
        }
    }
    return false
}
