// The port of pinyinjs's src/decode/measure-rule.ts.

/// The tag the dictionary gives a 量词.
private let measure = "q"

/// The mark that makes the number after it a position rather than a count.
///
/// 第三集团军 is the Third Army Group and not three 集团军, so the 集 the
/// dictionary tags `q` is counting nothing. Named `ORDINAL` in pinyinjs, where
/// it is private; renamed here because another file exports that name.
private let measureOrdinal = "第"

/// Where the number counting the character at a position starts, or `nil`
/// where nothing counts it.
///
/// An ordinal names a position, so 第十级别 is the tenth 级别 rather than ten
/// 级; and a numeral inside a longer word belongs to that word, so the 一 of
/// 唯一道路 is counting no 道 and the 二 of 十二月 no 月.
private func countedFrom(_ context: EdgeContext, _ at: Int) -> Int? {
    let characters = context.characters
    var from = at
    while from > 0 && quantityCharacters.contains(characters[js: from - 1] ?? "") {
        from -= 1
    }
    if from == at || characters[js: from - 1] == measureOrdinal {
        return nil
    }
    let before = wordEndingAt(context, at)
    let held = before.map { at - toCharacters($0).count } ?? at
    return held < from ? nil : from
}

/// A 量词 with a number in front of it does not start the next word.
///
/// 三个人 is three people and came out `sān gèrén`, because 个人 is a common
/// noun. The same swallow takes 一杯水 into 杯水 and 两家俱乐部 into 家俱;
/// digits reach it too, since a run decoded after a number sees that number.
///
/// The dictionary tags the 量词 `q`, while the characters that only look like
/// measure words here are not: 分 is `v`, 部 and 成 are `n`, 年 and 点 are `m`.
/// A word that is itself a 量词 is kept, since 分钟 and 点钟 are units.
///
/// Only the edge starting at the 量词 is forbidden, so 一辈子 and 一会儿,
/// entries covering the number too, survive whole.
let countedMeasure = EdgeRule(
    name: "counted-measure",
    verdictFor: { context in
        let characters = context.characters
        let edge = context.edge
        // A reading of a different length from its span says something about
        // how the characters are read rather than only about where they break:
        // 份儿 is `fènr` over two characters, and taking the edge away would
        // take the 儿化 with it.
        if edge.to - edge.from < 2
            || edge.reading.count != edge.to - edge.from
        {
            return .keep
        }
        let counted = countedFrom(context, edge.from)
        if counted == nil {
            return .keep
        }
        return tagOf(context, characters[js: edge.from]) == measure
            && edge.partOfSpeech != measure
            ? .forbid
            : .keep
    }
)
