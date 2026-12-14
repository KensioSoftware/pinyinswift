// The port of pinyinjs's src/format/inline-stretches.ts.

// Finding the stretches of Chinese in a text that is mostly something else.
//
// Which characters belong to a stretch and where one ends. Cutting a long one
// into sentences is InlineSentences.swift, and where one may start and end is
// InlineBounds.swift.

/// A piece of the text: Chinese to write a reading after, or anything else.
struct InlineSegment: Hashable, Sendable {
    let text: String
    let isChinese: Bool
}

private func isStretchCharacter(_ character: String) -> Bool {
    isInlineHan(character) || isChineseMark(character) || isNumberPart(character)
}

/// Split a text into its Chinese stretches and everything else.
///
/// A stretch is a run of Han characters, together with the Chinese punctuation
/// and the numbers written between them, trimmed so that it starts and ends on
/// something that belongs to it. Whitespace and Latin letters end one. The
/// segments concatenate back to the input exactly.
///
/// Each run of stretch characters is scanned once for its end and its last Han
/// character, and every start inside it reuses them.
func splitStretches(_ text: String) -> [InlineSegment] {
    let characters = toCharacters(text)
    var segments: [InlineSegment] = []
    var plain = ""
    var at = 0
    while at < characters.count {
        let run = runAt(characters, at)
        while at < run.end {
            guard let end = stretchEnd(characters, at, run) else {
                plain += characters[at]
                at += 1
                continue
            }
            flushPlain(&segments, &plain)
            segments.append(
                InlineSegment(text: characters.jsSlice(at, end).joined(), isChinese: true))
            at = end
        }
    }
    flushPlain(&segments, &plain)
    return segments
}

/// Push the plain text gathered so far as a segment, and empty it.
private func flushPlain(_ segments: inout [InlineSegment], _ plain: inout String) {
    if !plain.isEmpty {
        segments.append(InlineSegment(text: plain, isChinese: false))
    }
    plain = ""
}

/// The run of stretch characters from here: where it ends, and the position of
/// its last Han character (-1 for none). A character that cannot be in a
/// stretch is a run of its own with no Han.
private struct InlineRun {
    let end: Int
    let lastHan: Int
}

private func runAt(_ characters: [String], _ start: Int) -> InlineRun {
    var end = start
    var lastHan = -1
    while end < characters.count && isStretchCharacter(characters[end]) {
        if isInlineHan(characters[end]) {
            lastHan = end
        }
        end += 1
    }
    return InlineRun(end: max(end, start + 1), lastHan: lastHan)
}

/// Where a stretch starting here ends, or `nil` if none starts here.
///
/// The rest of the run is cut back to the last character the stretch may end
/// with. A stretch holding no Han is not one: `2024` on its own is English.
/// Trimming never passes a Han character, so the run's last Han says whether
/// any is left.
private func stretchEnd(_ characters: [String], _ start: Int, _ run: InlineRun) -> Int? {
    if run.lastHan < start || !canStart(characters, start, run.end) {
        return nil
    }
    var end = run.end
    while !canEnd(characters, start, end - 1) {
        end -= 1
    }
    return end
}
