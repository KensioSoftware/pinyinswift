// The port of pinyinjs's src/decode/erhua-rule.ts.

/// 儿 does not stand on its own where the dictionary attests the 儿化.
///
/// 这边儿, 上边儿 and 旁边儿 are listed and 那边儿 is not, so 我得跑到那边儿去
/// read the 儿 as a syllable of its own. This forbids the bare 儿 edge when the
/// character in front of it makes an attested 儿化 word, so the only paths left
/// are the ones that absorb it. It asserts nothing the dictionary does not
/// already say.
let attestedErhua = EdgeRule(name: "attested-erhua") { context in
    let characters = context.characters
    let edge = context.edge
    if edge.text != "儿" || edge.from == 0 {
        return .keep
    }
    let absorbed = "\(characters[js: edge.from - 1] ?? "")儿"
    let reading = context.dictionary.lookup(absorbed)?.reading
    return (reading?.jsAt(-1)?.erhua ?? false) ? .forbid : .keep
}
