// The port of pinyinjs's src/transcription/wade-giles-syllable.ts.

/// Read a normalised spelling out of one of the two indexes.
///
/// The tone is written on here and not judged. Narrowing to the tones
/// Mandarin writes belongs to the callers.
private func readFrom(
    _ index: [ExactString: [Spelt]],
    _ toKey: (String) -> String,
    _ spelling: String,
    _ tone: Tone?,
    _ isErhua: Bool
) -> [Syllable] {
    (index[ExactString(toKey(spelling))] ?? [])
        .filter { isMarksDropped($0.spelling, spelling) }
        .map { one in
            var syllable = one.syllable
            syllable.tone = tone
            if isErhua {
                syllable.erhua = true
            }
            return syllable
        }
}

/// Read a Wade-Giles syllable exactly as it is written: `chiu⁴` becomes 就
/// jiù.
///
/// Returns every syllable the spelling stands for, which is one for all but a
/// handful (`lo` is both 羅 luó and 咯 lo). Empty for anything that is not
/// Wade-Giles. A written tone narrows the list: `lo²` is 羅 luó alone.
public func readWadeGiles(_ text: String) -> [Syllable] {
    let (written, isErhua) = splitWadeGilesErhua(normaliseWadeGiles(text), false)
    let (spelling, tone) = splitWadeGilesTone(written)
    return narrowToAttested(readFrom(wadeGilesIndex.exact, { $0 }, spelling, tone, isErhua))
}

/// The same, allowing for the marks real-world Wade-Giles drops.
///
/// `chi` read exactly is 機 jī. Read loosely it is jī or 七 qī. The exact
/// readings come first.
public func readWadeGilesLoosely(_ text: String) -> [Syllable] {
    let exact = readWadeGiles(text)
    let (written, isErhua) = splitWadeGilesErhua(normaliseWadeGiles(text), true)
    let (spelling, tone) = splitWadeGilesTone(written)
    let loose = readFrom(wadeGilesIndex.loose, withoutWadeGilesMarks, spelling, tone, isErhua)

    return narrowToAttested(
        exact
            + loose.filter { syllable in
                exact.allSatisfy { other in
                    !isSameWadeGilesSyllable(other, syllable) || other.erhua != syllable.erhua
                }
            }
    )
}
